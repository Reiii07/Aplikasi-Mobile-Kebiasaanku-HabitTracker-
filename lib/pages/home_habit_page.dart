import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/habit_model.dart';
import '../models/quote_model.dart';
import '../state/auth_provider.dart';
import '../state/habit_provider.dart';
import '../widget/strava_habit_card.dart';

class HomeHabitPage extends StatefulWidget {
  const HomeHabitPage({super.key});

  @override
  State<HomeHabitPage> createState() => _HomeHabitPageState();
}

class _HomeHabitPageState extends State<HomeHabitPage> {
  late Future<QuoteModel> _quoteFuture;
  bool _isPostingFavorite = false;

  @override
  void initState() {
    super.initState();
    final habitProvider = context.read<HabitProvider>();
    _quoteFuture = habitProvider.fetchRemoteQuote();

    final auth = context.read<AuthProvider>();
    final currentUid = auth.userId ?? 'local-user';
    if ((habitProvider.activeUserId != currentUid ||
            habitProvider.habits.isEmpty) &&
        !habitProvider.isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        habitProvider.loadInitialData(userId: currentUid);
      });
    }
  }

  void _reloadQuote() {
    setState(() {
      _quoteFuture = context.read<HabitProvider>().fetchRemoteQuote();
    });
  }

  Future<void> _sendFavoriteQuote(QuoteModel quote) async {
    if (_isPostingFavorite) return;
    setState(() => _isPostingFavorite = true);

    try {
      final result = await context.read<HabitProvider>().sendFavoriteQuote(
        quote,
      );
      if (!mounted) return;
      final postId = result['id'] ?? 'OK';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kutipan favorit dikirim ke server (ID: $postId)!'),
        ),
      );
    } on TimeoutException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal mengirim kutipan: koneksi timeout.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengirim kutipan favorit: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isPostingFavorite = false);
      }
    }
  }

  Future<void> _handleCheckIn(HabitModel habit, bool currentlyDone) async {
    final provider = context.read<HabitProvider>();
    if (currentlyDone) {
      final shouldUncheck = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text('Batalkan Check-in "${habit.title}"?'),
          content: const Text(
            'Status selesai untuk hari ini akan dibatalkan.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Tutup'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Batalkan'),
            ),
          ],
        ),
      );
      if (shouldUncheck == true && mounted) {
        await provider.toggleHabitCompletion(habit, isCompleted: false);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Check-in "${habit.title}" dibatalkan.')),
        );
      }
      return;
    }

    final existingNote = provider.todayLogs[habit.id]?.quickNote ?? '';
    final noteController = TextEditingController(text: existingNote);
    final resultNote = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Check-in: ${habit.title}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Target: ${habit.targetPerWeek}x/minggu • ${habit.durationMinutes ?? 20} menit',
                style: Theme.of(dialogContext).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Catatan singkat sesi (opsional)',
                  hintText: 'Contoh: Selesai tepat waktu, fokus terjaga...',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Batal'),
            ),
            FilledButton.icon(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(noteController.text.trim()),
              icon: const Icon(Icons.bolt),
              label: const Text('Simpan Check-in'),
            ),
          ],
        );
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      noteController.dispose();
    });

    if (resultNote == null || !mounted) return;

    await provider.toggleHabitCompletion(
      habit,
      isCompleted: true,
      quickNote: resultNote,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Check-in "${habit.title}" tercatat!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    const stravaOrange = Color(0xFFFC4C02);
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'KebiasaanKu Feed',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              'Pelacakan Harian & Konsistensi',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
        actions: [
          Consumer<HabitProvider>(
            builder: (context, habitProvider, _) {
              return IconButton(
                tooltip: habitProvider.pendingSyncCount > 0
                    ? '${habitProvider.pendingSyncCount} data menunggu sinkronisasi'
                    : 'Sinkronkan data',
                onPressed: habitProvider.isSyncing
                    ? null
                    : () async {
                        final msg = await habitProvider.syncNow();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text(msg)));
                      },
                icon: Badge(
                  isLabelVisible: habitProvider.pendingSyncCount > 0,
                  label: Text('${habitProvider.pendingSyncCount}'),
                  child: habitProvider.isSyncing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sync),
                ),
              );
            },
          ),
        ],
      ),
      drawer: _AppDrawer(
        userEmail: auth.userEmail ?? 'Atlet Kebiasaan',
        onLogout: () async {
          Navigator.pop(context);
          await context.read<AuthProvider>().logout();
          if (!context.mounted) return;
          Navigator.pushNamedAndRemoveUntil(
            context,
            '/login',
            (route) => false,
          );
        },
      ),
      body: Consumer<HabitProvider>(
        builder: (context, habitProvider, _) {
          final habits = habitProvider.habits;
          final completedCount = habitProvider.completedTodayCount;
          final totalMinutes = habitProvider.completedMinutesToday;
          final overallStreak = habitProvider.currentStreak;

          return RefreshIndicator(
            onRefresh: () async {
              _reloadQuote();
              await habitProvider.syncNow();
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFC4C02), Color(0xFFFF7A3D)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Halo, ${auth.userEmail ?? 'Mahasiswa Hebat'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Bangun kebiasaan belajar, olahraga, dan tidur teratur.',
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _SummaryStatBox(
                              label: 'Selesai Hari Ini',
                              value: '$completedCount/${habits.length}',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _SummaryStatBox(
                              label: 'Durasi Tercapai',
                              value: '$totalMinutes mnt',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _SummaryStatBox(
                              label: 'Streak Aktif',
                              value: '$overallStreak hr',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _MotivationalQuoteCard(
                  quoteFuture: _quoteFuture,
                  isPostingFavorite: _isPostingFavorite,
                  onRefresh: _reloadQuote,
                  onSendFavorite: _sendFavoriteQuote,
                  loadCachedQuote: habitProvider.getCachedQuote,
                ),
                if (habitProvider.pendingSyncCount > 0) ...[
                  const SizedBox(height: 10),
                  Card(
                    color: Theme.of(
                      context,
                    ).colorScheme.secondaryContainer.withValues(alpha: 0.6),
                    child: ListTile(
                      dense: true,
                      leading: const Icon(Icons.cloud_upload_outlined),
                      title: Text(
                        '${habitProvider.pendingSyncCount} perubahan tersimpan lokal (offline-first)',
                      ),
                      trailing: TextButton(
                        onPressed: habitProvider.isSyncing
                            ? null
                            : () async {
                                final msg = await habitProvider.syncNow();
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(
                                  context,
                                ).showSnackBar(SnackBar(content: Text(msg)));
                              },
                        child: const Text('Sinkronkan'),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Kebiasaan Hari Ini',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => Navigator.pushNamed(context, '/stats'),
                      icon: const Icon(Icons.timeline, size: 18),
                      label: const Text('Statistik'),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                if (habitProvider.isLoading && habits.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (habits.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          const Icon(Icons.track_changes_outlined, size: 44),
                          const SizedBox(height: 10),
                          const Text(
                            'Belum ada kebiasaan terdaftar.',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Tambahkan kebiasaan pertamamu seperti belajar, olahraga, atau tidur teratur.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: () =>
                                Navigator.pushNamed(context, '/habit-form'),
                            icon: const Icon(Icons.add),
                            label: const Text('Tambah Kebiasaan'),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ...habits.map((habit) {
                    final todayLog = habitProvider.todayLogs[habit.id];
                    final isDone = todayLog?.isCompleted == true;
                    return StravaHabitCard(
                      title: habit.title,
                      category: habit.category,
                      targetPerWeek: habit.targetPerWeek,
                      weeklyCompletedCount: habitProvider.getHabitWeeklyCount(
                        habit.id,
                      ),
                      targetMinutes: habit.durationMinutes ?? 20,
                      reminderTime: habit.reminderTime,
                      streakDays: habitProvider.getHabitStreak(habit.id),
                      isCompletedToday: isDone,
                      isSynced: habit.isSynced && (todayLog?.isSynced ?? true),
                      lastNote: todayLog?.quickNote,
                      onCheckIn: () => _handleCheckIn(habit, isDone),
                      onTap: () => Navigator.pushNamed(
                        context,
                        '/habit-detail',
                        arguments: habit,
                      ),
                      onEdit: () => Navigator.pushNamed(
                        context,
                        '/habit-form',
                        arguments: habit,
                      ),
                    );
                  }),
                const SizedBox(height: 80),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: stravaOrange,
        foregroundColor: Colors.white,
        onPressed: () => Navigator.pushNamed(context, '/habit-form'),
        icon: const Icon(Icons.add),
        label: const Text('Kebiasaan Baru'),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (index) {
          if (index == 1) {
            Navigator.pushNamed(context, '/stats');
          } else if (index == 2) {
            Navigator.pushNamed(context, '/settings');
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dynamic_feed_outlined),
            selectedIcon: Icon(Icons.dynamic_feed),
            label: 'Feed',
          ),
          NavigationDestination(
            icon: Icon(Icons.show_chart_outlined),
            selectedIcon: Icon(Icons.show_chart),
            label: 'Statistik',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Pengaturan',
          ),
        ],
      ),
    );
  }
}

class _MotivationalQuoteCard extends StatelessWidget {
  final Future<QuoteModel> quoteFuture;
  final bool isPostingFavorite;
  final VoidCallback onRefresh;
  final Future<void> Function(QuoteModel quote) onSendFavorite;
  final Future<QuoteModel?> Function() loadCachedQuote;

  const _MotivationalQuoteCard({
    required this.quoteFuture,
    required this.isPostingFavorite,
    required this.onRefresh,
    required this.onSendFavorite,
    required this.loadCachedQuote,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: FutureBuilder<QuoteModel>(
          future: quoteFuture,
          builder: (context, snapshot) {
            // 1. Kondisi Loading
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Row(
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text('Memuat kutipan motivasi harian...'),
                  ),
                ],
              );
            }

            // 2. Kondisi Error atau Timeout (tampilkan pesan + fallback cache SharedPreferences)
            if (snapshot.hasError) {
              final isTimeout = snapshot.error is TimeoutException;
              return FutureBuilder<QuoteModel?>(
                future: loadCachedQuote(),
                builder: (context, cacheSnap) {
                  final cached = cacheSnap.data;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isTimeout ? Icons.timer_off : Icons.wifi_off,
                            size: 18,
                            color: theme.colorScheme.error,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isTimeout
                                  ? 'Koneksi API kutipan timeout. Menampilkan kutipan tersimpan.'
                                  : 'Gagal mengambil kutipan terbaru (offline).',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.error,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: onRefresh,
                            icon: const Icon(Icons.refresh, size: 18),
                            tooltip: 'Coba Lagi',
                          ),
                        ],
                      ),
                      if (cached != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          '"${cached.quote}"',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '— ${cached.author} (Cache Lokal)',
                          style: theme.textTheme.labelSmall,
                        ),
                      ],
                    ],
                  );
                },
              );
            }

            // 3. Kondisi Kosong
            final quote = snapshot.data;
            if (quote == null || quote.quote.trim().isEmpty) {
              return Row(
                children: [
                  const Expanded(
                    child: Text('Kutipan motivasi kosong dari server.'),
                  ),
                  TextButton.icon(
                    onPressed: onRefresh,
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('Muat Ulang'),
                  ),
                ],
              );
            }

            // 4. Kondisi Sukses
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.format_quote,
                      color: Color(0xFFFC4C02),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Kutipan Motivasi Hari Ini',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: onRefresh,
                      icon: const Icon(Icons.refresh, size: 18),
                      tooltip: 'Kutipan Baru (GET)',
                    ),
                  ],
                ),
                Text(
                  '"${quote.quote}"',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '— ${quote.author}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: isPostingFavorite
                          ? null
                          : () => onSendFavorite(quote),
                      icon: isPostingFavorite
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.favorite_border, size: 16),
                      label: const Text('Favoritkan'),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _AppDrawer extends StatelessWidget {
  final String userEmail;
  final VoidCallback onLogout;

  const _AppDrawer({
    required this.userEmail,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UserAccountsDrawerHeader(
            decoration: const BoxDecoration(color: Color(0xFFFC4C02)),
            accountName: const Text('KebiasaanKu'),
            accountEmail: Text(userEmail),
            currentAccountPicture: const CircleAvatar(
              backgroundColor: Colors.white,
              child: Icon(
                Icons.local_fire_department,
                color: Color(0xFFFC4C02),
                size: 30,
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.dynamic_feed_outlined),
            title: const Text('Feed Kebiasaan'),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Icon(Icons.add_circle_outline),
            title: const Text('Tambah Kebiasaan Baru'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/habit-form');
            },
          ),
          ListTile(
            leading: const Icon(Icons.show_chart),
            title: const Text('Statistik & Streak'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/stats');
            },
          ),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text('Pengaturan & Sinkronisasi'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/settings');
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Keluar'),
            onTap: onLogout,
          ),
        ],
      ),
    );
  }
}

class _SummaryStatBox extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryStatBox({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
