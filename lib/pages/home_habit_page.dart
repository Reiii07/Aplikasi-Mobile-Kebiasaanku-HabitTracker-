import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../main.dart';
import '../models/habit_model.dart';
import '../models/quote_model.dart';
import '../services/firebase_service.dart';
import '../state/app_settings_provider.dart';
import '../state/auth_provider.dart';
import '../state/habit_provider.dart';
import '../storage/prefs_helper.dart';

class HomeHabitPage extends StatefulWidget {
  const HomeHabitPage({super.key});

  @override
  State<HomeHabitPage> createState() => _HomeHabitPageState();
}

class _HomeHabitPageState extends State<HomeHabitPage> {
  late Future<QuoteModel> _quoteFuture;
  bool _isPostingFavorite = false;
  String? _displayName;

  @override
  void initState() {
    super.initState();
    _loadDisplayName();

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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _initFcmIfReady(currentUid);
    });
  }

  Future<void> _initFcmIfReady(String userId) async {
    final firebaseService = FirebaseService();
    if (!firebaseService.isFirebaseReady) return;
    final settingsProvider = context.read<AppSettingsProvider>();
    final token = await firebaseService.initializeMessaging(
      prefsHelper: PrefsHelper(),
      userId: userId,
      onForegroundMessage: (message) {
        final title = message.notification?.title ?? 'Pengingat KebiasaanKu';
        final body =
            message.notification?.body ?? 'Waktunya cek kebiasaan harianmu!';
        rootScaffoldMessengerKey.currentState?.showSnackBar(
          SnackBar(content: Text('$title — $body')),
        );
      },
      onOpenedFromNotification: (message) {
        final title = message.notification?.title ?? 'Pengingat KebiasaanKu';
        final body = message.notification?.body ?? 'Notifikasi dibuka.';
        rootScaffoldMessengerKey.currentState?.showSnackBar(
          SnackBar(content: Text('$title — $body')),
        );
      },
    );
    if (mounted && token != null) {
      settingsProvider.setFcmToken(token);
    }
  }

  Future<void> _loadDisplayName() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('display_name')?.trim();
    if (!mounted) return;
    if (saved != null && saved.isNotEmpty) {
      setState(() => _displayName = saved);
      return;
    }
    final auth = context.read<AuthProvider>();
    final authName = auth.displayName?.trim();
    if (authName != null && authName.isNotEmpty) {
      await prefs.setString('display_name', authName);
      if (mounted) setState(() => _displayName = authName);
      return;
    }
    final uid = auth.userId;
    if (uid != null && uid.isNotEmpty) {
      final remoteName = await FirebaseService().fetchUserDisplayName(uid);
      if (remoteName != null && remoteName.isNotEmpty) {
        await prefs.setString('display_name', remoteName);
        if (mounted) setState(() => _displayName = remoteName);
      }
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

  Future<void> _toggleHabitToday(HabitModel habit, bool currentlyDone) async {
    final nextDone = !currentlyDone;
    await context.read<HabitProvider>().toggleHabitCompletion(
      habit,
      isCompleted: nextDone,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          nextDone
              ? '"${habit.title}" ditandai selesai!'
              : '"${habit.title}" ditandai belum selesai.',
        ),
      ),
    );
  }

  Color _categoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'belajar':
        return const Color(0xFF2563EB);
      case 'olahraga':
        return const Color(0xFFFC4C02);
      case 'tidur teratur':
        return const Color(0xFF6D28D9);
      default:
        return const Color(0xFF0F766E);
    }
  }

  String _todayFormatted() {
    final now = DateTime.now();
    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${days[now.weekday - 1]}, ${now.day} ${months[now.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    const brandOrange = Color(0xFFFC4C02);
    const haloOrangeBorder = Color(0xFFFF5500);
    final auth = context.watch<AuthProvider>();
    final theme = Theme.of(context);
    final greetingName =
        _displayName ?? auth.displayName ?? auth.userEmail ?? 'Mahasiswa Hebat';

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'KebiasaanKu',
          style: TextStyle(fontWeight: FontWeight.w700),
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
        userName: greetingName,
        userEmail: auth.userEmail ?? 'Mode Lokal',
        onLogout: () async {
          Navigator.pop(context);
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove('display_name');
          if (!context.mounted) return;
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
          final completionRatio = habitProvider.completionRatioToday;

          return RefreshIndicator(
            onRefresh: () async {
              await _loadDisplayName();
              _reloadQuote();
              await habitProvider.syncNow();
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                // Hanya kartu Halo yang diberi border oranye tebal + aksen halus
                Container(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: haloOrangeBorder,
                      width: 3.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: haloOrangeBorder.withValues(alpha: 0.22),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _todayFormatted(),
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: brandOrange,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Halo, $greetingName',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${(completionRatio * 100).round()}%',
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: brandOrange,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: completionRatio,
                            minHeight: 7,
                            backgroundColor: brandOrange.withValues(alpha: 0.12),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              brandOrange,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _SummaryMetric(
                                label: 'Selesai Hari Ini',
                                value: '$completedCount/${habits.length}',
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 28,
                              color: theme.colorScheme.outlineVariant,
                            ),
                            Expanded(
                              child: _SummaryMetric(
                                label: 'Total Durasi',
                                value: '$totalMinutes mnt',
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 28,
                              color: theme.colorScheme.outlineVariant,
                            ),
                            Expanded(
                              child: _SummaryMetric(
                                label: 'Streak Aktif',
                                value: '$overallStreak hari',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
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
                    child: ListTile(
                      dense: true,
                      leading: const Icon(
                        Icons.cloud_upload_outlined,
                        color: brandOrange,
                      ),
                      title: Text(
                        '${habitProvider.pendingSyncCount} perubahan menunggu sinkronisasi',
                        style: const TextStyle(fontSize: 13),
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
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Kebiasaan Hari Ini',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton.icon(
                          onPressed: () =>
                              Navigator.pushNamed(context, '/daily-logs'),
                          icon: const Icon(
                            Icons.fact_check_outlined,
                            size: 18,
                          ),
                          label: const Text('Catatan'),
                        ),
                        TextButton.icon(
                          onPressed: () =>
                              Navigator.pushNamed(context, '/stats'),
                          icon: const Icon(Icons.bar_chart_rounded, size: 18),
                          label: const Text('Statistik'),
                        ),
                      ],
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
                          Icon(
                            Icons.track_changes_outlined,
                            size: 40,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Belum ada kebiasaan terdaftar.',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Tambahkan kebiasaan seperti belajar, olahraga, atau tidur teratur.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: brandOrange,
                              foregroundColor: Colors.white,
                            ),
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
                    final weeklyCount = habitProvider.getHabitWeeklyCount(
                      habit.id,
                    );
                    final streak = habitProvider.getHabitStreak(habit.id);
                    final isSynced =
                        habit.isSynced && (todayLog?.isSynced ?? true);
                    final accent = _categoryColor(habit.category);
                    final weeklyProgress = habit.targetPerWeek == 0
                        ? 0.0
                        : (weeklyCount / habit.targetPerWeek).clamp(0.0, 1.0);

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => Navigator.pushNamed(
                          context,
                          '/habit-detail',
                          arguments: habit,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 4,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: isDone ? Colors.green : accent,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          habit.title,
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                                decoration: isDone
                                                    ? TextDecoration.lineThrough
                                                    : null,
                                              ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${habit.category} • ${habit.reminderTime}',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: theme.colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    isSynced
                                        ? Icons.cloud_done_outlined
                                        : Icons.cloud_off,
                                    size: 17,
                                    color: isSynced
                                        ? Colors.green
                                        : theme.colorScheme.outline,
                                  ),
                                  IconButton(
                                    tooltip: 'Edit Kebiasaan',
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 20,
                                    ),
                                    onPressed: () => Navigator.pushNamed(
                                      context,
                                      '/habit-form',
                                      arguments: habit,
                                    ),
                                  ),
                                ],
                              ),
                              if ((todayLog?.quickNote ?? '').isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  'Catatan: ${todayLog!.quickNote}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontStyle: FontStyle.italic,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: weeklyProgress,
                                  minHeight: 5,
                                  backgroundColor: accent.withValues(alpha: 0.12),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    isDone ? Colors.green : accent,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '$weeklyCount/${habit.targetPerWeek}x minggu  •  ${habit.durationMinutes ?? 20} mnt  •  Streak $streak hr',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor:
                                          isDone ? Colors.green : brandOrange,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 8,
                                      ),
                                      minimumSize: const Size(0, 36),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    onPressed: () =>
                                        _toggleHabitToday(habit, isDone),
                                    child: Text(
                                      isDone ? 'Selesai' : 'Check-in',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: brandOrange,
        foregroundColor: Colors.white,
        onPressed: () => Navigator.pushNamed(context, '/habit-form'),
        icon: const Icon(Icons.add),
        label: const Text('Kebiasaan Baru'),
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _MotivationalQuoteCard extends StatelessWidget {
  final Future<QuoteModel> quoteFuture;
  final bool isPostingFavorite;
  final VoidCallback onRefresh;
  final Future<void> Function(QuoteModel quote) onSendFavorite;
  final Future<QuoteModel?> Function() loadCachedQuote;

  static const List<(String quote, String author)> _idQuotes = [
    (
      'Perbaikan kecil setiap hari menumpuk menjadi hasil yang besar.',
      'KebiasaanKu',
    ),
    ('Konsistensi lebih penting daripada kesempurnaan.', 'KebiasaanKu'),
    (
      'Mulailah dari langkah kecil hari ini; besok akan berterima kasih.',
      'KebiasaanKu',
    ),
    ('Disiplin adalah jembatan antara tujuan dan pencapaian.', 'Jim Rohn'),
    ('Kita adalah apa yang kita lakukan berulang kali.', 'Aristoteles'),
    ('Fokus pada proses hari ini, hasilnya akan mengikuti.', 'KebiasaanKu'),
  ];

  static const Map<String, String> _authorTranslations = {
    'unknown': 'Tidak diketahui',
    'anonymous': 'Anonim',
    'albert einstein': 'Albert Einstein',
    'aristotle': 'Aristoteles',
    'confucius': 'Konfusius',
    'seneca': 'Seneca',
    'marcus aurelius': 'Marcus Aurelius',
    'walt disney': 'Walt Disney',
    'mahatma gandhi': 'Mahatma Gandhi',
    'nelson mandela': 'Nelson Mandela',
    'steve jobs': 'Steve Jobs',
    'lao tzu': 'Lao Tzu',
    'jim rohn': 'Jim Rohn',
  };

  const _MotivationalQuoteCard({
    required this.quoteFuture,
    required this.isPostingFavorite,
    required this.onRefresh,
    required this.onSendFavorite,
    required this.loadCachedQuote,
  });

  (String quote, String author) _resolveIndonesianQuote(QuoteModel? raw) {
    final fallbackAuthor = _translateAuthor(raw?.author ?? '');
    final cleaned = (raw?.quote ?? '').trim();
    if (cleaned.isEmpty) {
      return _idQuotes.first;
    }

    final lower = cleaned.toLowerCase();
    const idMarkers = [
      'yang ',
      'dan ',
      'untuk ',
      'hari ',
      'lebih ',
      'bukan ',
      'tidak ',
      'harus ',
      'mulai ',
      'konsistensi',
      'kebiasaan',
      'disiplin',
      'masa depan',
    ];
    if (idMarkers.any((m) => lower.contains(m))) {
      return (cleaned, fallbackAuthor);
    }

    final hash = cleaned.codeUnits.fold<int>(
      0,
      (acc, c) => (acc + c) & 0x7fffffff,
    );
    final picked = _idQuotes[hash % _idQuotes.length];
    final author = (raw?.author ?? '').trim().isEmpty
        ? picked.$2
        : fallbackAuthor;
    return (picked.$1, author);
  }

  String _translateAuthor(String author) {
    final trimmed = author.trim();
    if (trimmed.isEmpty) return 'KebiasaanKu';
    return _authorTranslations[trimmed.toLowerCase()] ?? trimmed;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const brandOrange = Color(0xFFFC4C02);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: FutureBuilder<QuoteModel>(
          future: quoteFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Row(
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Expanded(child: Text('Memuat kutipan motivasi harian...')),
                ],
              );
            }

            if (snapshot.hasError) {
              final isTimeout = snapshot.error is TimeoutException;
              return FutureBuilder<QuoteModel?>(
                future: loadCachedQuote(),
                builder: (context, cacheSnap) {
                  final cached = cacheSnap.data;
                  final resolved = _resolveIndonesianQuote(cached);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isTimeout ? Icons.timer_off : Icons.wifi_off,
                            size: 17,
                            color: theme.colorScheme.error,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isTimeout
                                  ? 'Koneksi API kutipan habis waktu. Menampilkan kutipan tersimpan.'
                                  : 'Gagal mengambil kutipan terbaru (mode luring).',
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
                      const SizedBox(height: 6),
                      Text(
                        '"${resolved.$1}"',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '— ${resolved.$2} (Simpanan Lokal)',
                        style: theme.textTheme.labelSmall,
                      ),
                    ],
                  );
                },
              );
            }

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

            final resolved = _resolveIndonesianQuote(quote);
            final quoteId = resolved.$1;
            final authorId = resolved.$2;
            final translatedQuote = QuoteModel(
              id: quote.id,
              quote: quoteId,
              author: authorId,
            );

            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 3,
                    decoration: BoxDecoration(
                      color: brandOrange,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Kutipan Hari Ini',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: onRefresh,
                              icon: const Icon(Icons.refresh, size: 18),
                              tooltip: 'Kutipan Baru (GET)',
                            ),
                          ],
                        ),
                        Text(
                          '"$quoteId"',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontStyle: FontStyle.italic,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '— $authorId',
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
                                  : () => onSendFavorite(translatedQuote),
                              icon: isPostingFavorite
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.favorite_border, size: 16),
                              label: const Text('Favoritkan'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AppDrawer extends StatelessWidget {
  final String userName;
  final String userEmail;
  final VoidCallback onLogout;

  const _AppDrawer({
    required this.userName,
    required this.userEmail,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const brandOrange = Color(0xFFFC4C02);

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: brandOrange.withValues(alpha: 0.14),
                    child: Text(
                      userName.isNotEmpty ? userName[0].toUpperCase() : 'K',
                      style: const TextStyle(
                        color: brandOrange,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          userName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          userEmail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  ListTile(
                    leading: const Icon(Icons.home_outlined),
                    title: const Text('KebiasaanKu'),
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
                    leading: const Icon(Icons.fact_check_outlined),
                    title: const Text('Catatan Harian'),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, '/daily-logs');
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.bar_chart_rounded),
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
                ],
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: Icon(Icons.logout, color: theme.colorScheme.error),
              title: Text(
                'Keluar',
                style: TextStyle(color: theme.colorScheme.error),
              ),
              onTap: onLogout,
            ),
          ],
        ),
      ),
    );
  }
}