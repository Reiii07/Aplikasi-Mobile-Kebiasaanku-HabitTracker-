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

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsProvider>();
    final auth = context.watch<AuthProvider>();
    final habitProvider = context.watch<HabitProvider>();
    final firebaseReady = FirebaseService().isFirebaseReady;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('Mode Gelap'),
            subtitle: const Text('Simpan tema aplikasi di shared_preferences'),
            value: settings.isDarkMode,
            onChanged: (val) {
              context.read<AppSettingsProvider>().toggleDarkMode(val);
            },
          ),
          SwitchListTile(
            title: const Text('Pengingat Harian (FCM)'),
            subtitle: const Text('Aktifkan notifikasi pengingat kebiasaan'),
            value: settings.isReminderActive,
            onChanged: (val) {
              context.read<AppSettingsProvider>().toggleReminder(
                val,
                userId: auth.userId,
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.access_time),
            title: const Text('Jam Pengingat Default'),
            subtitle: Text('Pukul ${settings.defaultReminderTime}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _pickDefaultReminderTime(context),
          ),
          const Divider(),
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
                      final msg = await context.read<HabitProvider>().syncNow();
                      await settings.refreshSyncMetadata();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text(msg)));
                    },
              child: Text(habitProvider.isSyncing ? 'Sync...' : 'Sinkronkan'),
            ),
          ),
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
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Keluar Akun'),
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
        ],
      ),
    );
  }
}
