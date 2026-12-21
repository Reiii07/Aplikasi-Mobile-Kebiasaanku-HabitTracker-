import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/firebase_service.dart';
import '../state/app_settings_provider.dart';
import '../state/auth_provider.dart';
import '../state/habit_provider.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _pickDefaultReminderTime(BuildContext context) async {
    final settings = context.read<AppSettingsProvider>();
    final auth = context.read<AuthProvider>();
    final parts = settings.defaultReminderTime.split(':');
    final initialHour = int.tryParse(parts.first) ?? 7;
    final initialMinute = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;

    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initialHour, minute: initialMinute),
    );
    if (picked == null || !context.mounted) return;

    final hh = picked.hour.toString().padLeft(2, '0');
    final mm = picked.minute.toString().padLeft(2, '0');
    await settings.setDefaultReminderTime('$hh:$mm', userId: auth.userId);
  }

  Future<void> _showEditProfileDialog(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final firebaseReady = FirebaseService().isFirebaseReady;
    final currentUser = firebaseReady ? FirebaseAuth.instance.currentUser : null;
    final uid = auth.userId ?? currentUser?.uid;

    if (!firebaseReady || uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Firebase/akun belum aktif untuk mengubah profil.'),
        ),
      );
      return;
    }

    String initialName = currentUser?.displayName?.trim() ?? '';
    if (initialName.isEmpty) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .get();
        initialName = (doc.data()?['displayName'] as String?)?.trim() ?? '';
      } catch (_) {}
    }
    if (initialName.isEmpty) {
      initialName = auth.userEmail?.split('@').first ?? '';
    }

    final controller = TextEditingController(text: initialName);
    final formKey = GlobalKey<FormState>();
    bool isSaving = false;
    String? errorText;

    if (!context.mounted) {
      controller.dispose();
      return;
    }

    final updatedName = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> submit() async {
              if (!formKey.currentState!.validate()) return;
              final newName = controller.text.trim();

              setDialogState(() {
                isSaving = true;
                errorText = null;
              });

              try {
                final user = FirebaseAuth.instance.currentUser;
                if (user != null && user.uid == uid) {
                  await user.updateDisplayName(newName);
                  await user.reload();
                }

                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(uid)
                    .set({
                      'uid': uid,
                      'displayName': newName,
                      'email': auth.userEmail ?? user?.email,
                      'updatedAt': FieldValue.serverTimestamp(),
                    }, SetOptions(merge: true));

                if (!dialogContext.mounted) return;
                Navigator.of(dialogContext).pop(newName);
              } on FirebaseException catch (e) {
                setDialogState(() {
                  isSaving = false;
                  errorText = e.message ?? 'Gagal memperbarui profil.';
                });
              } catch (e) {
                setDialogState(() {
                  isSaving = false;
                  errorText = 'Terjadi kesalahan: $e';
                });
              }
            }

            return AlertDialog(
              title: const Text('Ubah Profil'),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: controller,
                      enabled: !isSaving,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Nama Lengkap',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final v = value?.trim() ?? '';
                        if (v.isEmpty) return 'Nama tidak boleh kosong';
                        if (v.length < 2) return 'Minimal 2 karakter';
                        return null;
                      },
                      onFieldSubmitted: (_) => submit(),
                    ),
                    if (errorText != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        errorText!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: isSaving ? null : submit,
                  child: isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();
    if (updatedName == null || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Profil diubah menjadi "$updatedName".')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsProvider>();
    final auth = context.watch<AuthProvider>();
    final habitProvider = context.watch<HabitProvider>();
    final firebaseReady = FirebaseService().isFirebaseReady;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Ubah Profil'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showEditProfileDialog(context),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Preferensi Aplikasi',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Mode Gelap'),
                  value: settings.isDarkMode,
                  onChanged: (val) {
                    context.read<AppSettingsProvider>().toggleDarkMode(val);
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Pengingat Harian (FCM)'),
                  subtitle: const Text(
                    'Aktifkan notifikasi pengingat kebiasaan',
                  ),
                  value: settings.isReminderActive,
                  onChanged: (val) {
                    context.read<AppSettingsProvider>().toggleReminder(
                      val,
                      userId: auth.userId,
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.access_time),
                  title: const Text('Jam Pengingat Default'),
                  subtitle: Text('Pukul ${settings.defaultReminderTime}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _pickDefaultReminderTime(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Data & Cloud',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.cloud_sync_outlined),
                  title: const Text('Sinkronisasi Offline-First'),
                  subtitle: Text(
                    habitProvider.pendingSyncCount > 0
                        ? '${habitProvider.pendingSyncCount} data belum tersinkron ke Firestore'
                        : 'Semua data lokal SQLite sudah mutakhir',
                  ),
                  trailing: FilledButton.tonal(
                    onPressed: habitProvider.isSyncing
                        ? null
                        : () async {
                            final msg = await context
                                .read<HabitProvider>()
                                .syncNow();
                            await settings.refreshSyncMetadata();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(
                              context,
                            ).showSnackBar(SnackBar(content: Text(msg)));
                          },
                    child: Text(
                      habitProvider.isSyncing ? 'Sync...' : 'Sinkronkan',
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.notifications_active_outlined),
                  title: const Text('Status Firebase & FCM'),
                  subtitle: Text(
                    firebaseReady
                        ? (settings.fcmToken != null
                              ? 'Firebase aktif • Token FCM tersimpan'
                              : 'Firebase aktif • Token FCM menunggu perangkat')
                        : 'Mode lokal SQLite (jalankan flutterfire configure untuk Cloud)',
                  ),
                  trailing: null,
                ),
                ValueListenableBuilder<String?>(
                  valueListenable: FirebaseService.lastNotificationGlobal,
                  builder: (context, lastNotif, _) {
                    if (lastNotif == null || lastNotif.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return Column(
                      children: [
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.mark_chat_unread_outlined),
                          title: const Text('Notifikasi FCM Terakhir'),
                          subtitle: Text(lastNotif),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: Icon(
                Icons.logout,
                color: Theme.of(context).colorScheme.error,
              ),
              title: Text(
                'Keluar Akun',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              subtitle: Text(auth.userEmail ?? 'Belum masuk'),
              onTap: () async {
                await context.read<AuthProvider>().logout();
                if (!context.mounted) return;
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/login',
                  (route) => false,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}