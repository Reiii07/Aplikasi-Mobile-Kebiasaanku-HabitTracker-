import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

enum _HabitFilter { all, pending, done }

class HomeHabitPage extends StatefulWidget {
  final ValueChanged<int>? onSelectTab;

  const HomeHabitPage({super.key, this.onSelectTab});

  @override
  State<HomeHabitPage> createState() => _HomeHabitPageState();
}

class _HomeHabitPageState extends State<HomeHabitPage> {
  static const Color _brandOrange = Color(0xFFFC4C02);
  static const Color _doneGreenLight = Color(0xFF15803D);
  static const Color _doneGreenDark = Color(0xFF4ADE80);
  static const String _favoriteQuotesPrefsKey = 'favorite_quote_keys_v1';

  late Future<QuoteModel> _quoteFuture;
  bool _isPostingFavorite = false;
  String? _displayName;
  _HabitFilter _filter = _HabitFilter.all;
  Set<String> _favoriteQuoteKeys = <String>{};

  @override
  void initState() {
    super.initState();
    _loadDisplayName();
    _loadFavoriteQuotes();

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

  Future<void> _loadFavoriteQuotes() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_favoriteQuotesPrefsKey) ?? const [];
    if (!mounted) return;
    setState(() => _favoriteQuoteKeys = saved.toSet());
  }

  String _quoteKey(QuoteModel quote) =>
      '${quote.author.trim()}|${quote.quote.trim()}';

  Future<void> _initFcmIfReady(String userId) async {
    final firebaseService = FirebaseService();
    if (!firebaseService.isFirebaseReady) return;
    final settingsProvider = context.read<AppSettingsProvider>();
    final token = await firebaseService.initializeMessaging(
      prefsHelper: PrefsHelper(),
      userId: userId,
      onForegroundMessage: (message) {
        final title = message.notification?.title ?? 'KebiasaanKu';
        final body = message.notification?.body ?? 'Waktunya cek kebiasaan.';
        rootScaffoldMessengerKey.currentState?.showSnackBar(
          SnackBar(content: Text('$title · $body')),
        );
      },
      onOpenedFromNotification: (message) {
        final title = message.notification?.title ?? 'KebiasaanKu';
        final body = message.notification?.body ?? 'Notifikasi dibuka.';
        rootScaffoldMessengerKey.currentState?.showSnackBar(
          SnackBar(content: Text('$title · $body')),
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
    final key = _quoteKey(quote);
    if (_favoriteQuoteKeys.contains(key)) {
      HapticFeedback.lightImpact();
      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kutipan ini sudah ada di favorit.')),
      );
      return;
    }

    if (_isPostingFavorite) return;
    setState(() => _isPostingFavorite = true);

    try {
      final result = await context.read<HabitProvider>().sendFavoriteQuote(
        quote,
      );
      final updated = {..._favoriteQuoteKeys, key};
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_favoriteQuotesPrefsKey, updated.toList());
      if (!mounted) return;
      setState(() => _favoriteQuoteKeys = updated);

      ScaffoldMessenger.of(context).clearSnackBars();
      if (result.synced) {
        final postId = result.serverResponse?['id'] ?? 'OK';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Tersimpan ke favorit (ID: $postId)')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.cloud_off, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(result.message)),
              ],
            ),
          ),
        );
      }
    } on TimeoutException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Kutipan tersimpan lokal, tetapi sinkronisasi habis waktu.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
    } finally {
      if (mounted) setState(() => _isPostingFavorite = false);
    }
  }

  Future<void> _completeHabitToday(HabitModel habit, bool currentlyDone) async {
    if (currentlyDone) return;
    HapticFeedback.selectionClick();
    await context.read<HabitProvider>().toggleHabitCompletion(
      habit,
      isCompleted: true,
    );
  }

  void _openStatsTab() {
    if (widget.onSelectTab != null) {
      widget.onSelectTab!(2);
    } else if (MainShellPage.of(context) != null) {
      MainShellPage.of(context)!.selectTab(2);
    } else {
      Navigator.pushReplacementNamed(context, '/stats');
    }
  }

  (Color color, IconData icon) _categoryStyle(String category, bool isDark) {
    switch (category.toLowerCase()) {
      case 'belajar':
        return (
          isDark ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8),
          Icons.menu_book_rounded,
        );
      case 'olahraga':
        return (
          isDark ? const Color(0xFFFF8A52) : _brandOrange,
          Icons.directions_run_rounded,
        );
      case 'tidur teratur':
        return (
          isDark ? const Color(0xFFD8B4FE) : const Color(0xFF6D28D9),
          Icons.bedtime_rounded,
        );
      default:
        return (
          isDark ? const Color(0xFF5EEAD4) : const Color(0xFF0F766E),
          Icons.bolt_rounded,
        );
    }
  }

  String _todayFormatted() {
    final now = DateTime.now();
    const days = [
      'SENIN',
      'SELASA',
      'RABU',
      'KAMIS',
      'JUMAT',
      'SABTU',
      'MINGGU',
    ];
    final day = now.day.toString().padLeft(2, '0');
    final month = now.month.toString().padLeft(2, '0');
    return '${days[now.weekday - 1]}, $day/$month/${now.year}';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final doneGreen = isDark ? _doneGreenDark : _doneGreenLight;

    final canvasBg = isDark ? const Color(0xFF0D0F13) : const Color(0xFFF6F5F3);
    final cardSurface = isDark ? const Color(0xFF151921) : Colors.white;
    final hairline = isDark ? const Color(0xFF252B36) : const Color(0xFFE6E3DF);

    final rawName =
        _displayName ?? auth.displayName ?? auth.userEmail ?? 'Kamu';
    final shortName = rawName.split(' ').first;

    return Scaffold(
      backgroundColor: canvasBg,
      appBar: AppBar(
        backgroundColor: canvasBg,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 16,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.local_fire_department_rounded,
              color: _brandOrange,
            ),
            const SizedBox(width: 8),
            Text(
              'KebiasaanKu',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
        actions: [
          Consumer<HabitProvider>(
            builder: (context, habitProvider, _) {
              return IconButton(
                tooltip: 'Sinkronkan',
                onPressed: habitProvider.isSyncing
                    ? null
                    : () async {
                        final msg = await habitProvider.syncNow();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(msg)));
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
                      : const Icon(Icons.sync_rounded),
                ),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                backgroundColor: _brandOrange.withValues(
                  alpha: isDark ? 0.22 : 0.12,
                ),
                foregroundColor: isDark
                    ? const Color(0xFFFF8A52)
                    : _brandOrange,
              ),
              onPressed: () => Navigator.pushNamed(context, '/habit-form'),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text(
                'Baru',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
      body: Consumer<HabitProvider>(
        builder: (context, habitProvider, _) {
          final habits = habitProvider.habits;
          final completedCount = habitProvider.completedTodayCount;
          final totalMinutes = habitProvider.completedMinutesToday;
          final overallStreak = habitProvider.currentStreak;
          final completionRatio = habitProvider.completionRatioToday;

          final filteredHabits = habits.where((habit) {
            final isDone =
                habitProvider.todayLogs[habit.id]?.isCompleted == true;
            return switch (_filter) {
              _HabitFilter.all => true,
              _HabitFilter.pending => !isDone,
              _HabitFilter.done => isDone,
            };
          }).toList();

          return RefreshIndicator(
            color: _brandOrange,
            onRefresh: () async {
              await _loadDisplayName();
              _reloadQuote();
              await habitProvider.syncNow();
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 36),
              children: [
                Text(
                  _todayFormatted(),
                  style: theme.textTheme.labelMedium?.copyWith(
                    letterSpacing: 0.9,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Text(
                        'Halo, $shortName!',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: cardSurface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: hairline),
                      ),
                      child: Text(
                        '$totalMinutes mnt · $overallStreak hr',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: isDark
                              ? const Color(0xFFFCD34D)
                              : const Color(0xFF92400E),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _SolidHeroBanner(
                  completionRatio: completionRatio,
                  completedCount: completedCount,
                  totalHabits: habits.length,
                  quoteFuture: _quoteFuture,
                  isPostingFavorite: _isPostingFavorite,
                  favoriteQuoteKeys: _favoriteQuoteKeys,
                  quoteKeyBuilder: _quoteKey,
                  onRefreshQuote: _reloadQuote,
                  onSendFavoriteQuote: _sendFavoriteQuote,
                  loadCachedQuote: habitProvider.getCachedQuote,
                ),
                if (habitProvider.pendingSyncCount > 0) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: _brandOrange.withValues(
                        alpha: isDark ? 0.16 : 0.10,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.cloud_upload_rounded,
                          size: 18,
                          color: _brandOrange,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${habitProvider.pendingSyncCount} belum tersinkron',
                            style: theme.textTheme.labelLarge,
                          ),
                        ),
                        TextButton(
                          onPressed: habitProvider.isSyncing
                              ? null
                              : () async {
                                  final msg = await habitProvider.syncNow();
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(
                                    context,
                                  ).showSnackBar(SnackBar(content: Text(msg)));
                                },
                          child: const Text('Sinkron'),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Row(
                  children: [
                    Text(
                      'Target Hari Ini',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: _openStatsTab,
                      child: const Text('Statistik'),
                    ),
                  ],
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterPill(
                        label: 'Semua ${habits.length}',
                        selected: _filter == _HabitFilter.all,
                        color: isDark ? const Color(0xFFFF8A52) : _brandOrange,
                        onTap: () => setState(() => _filter = _HabitFilter.all),
                      ),
                      const SizedBox(width: 8),
                      _FilterPill(
                        label:
                            'Sisa ${(habits.length - completedCount).clamp(0, habits.length)}',
                        selected: _filter == _HabitFilter.pending,
                        color: isDark
                            ? const Color(0xFF93C5FD)
                            : const Color(0xFF1D4ED8),
                        onTap: () =>
                            setState(() => _filter = _HabitFilter.pending),
                      ),
                      const SizedBox(width: 8),
                      _FilterPill(
                        label: 'Selesai $completedCount',
                        selected: _filter == _HabitFilter.done,
                        color: doneGreen,
                        onTap: () =>
                            setState(() => _filter = _HabitFilter.done),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (habitProvider.isLoading && habits.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (habits.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: cardSurface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: hairline),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.track_changes_rounded,
                          size: 32,
                          color: _brandOrange,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Belum ada kebiasaan',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: _brandOrange,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () =>
                              Navigator.pushNamed(context, '/habit-form'),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Tambah'),
                        ),
                      ],
                    ),
                  )
                else if (filteredHabits.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: Text(
                        _filter == _HabitFilter.pending
                            ? 'Semua tuntas hari ini.'
                            : 'Belum ada yang selesai.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                else
                  ...filteredHabits.map((habit) {
                    final todayLog = habitProvider.todayLogs[habit.id];
                    final isDone = todayLog?.isCompleted == true;
                    final weeklyCount = habitProvider.getHabitWeeklyCount(
                      habit.id,
                    );
                    final streak = habitProvider.getHabitStreak(habit.id);
                    final (catColor, catIcon) = _categoryStyle(
                      habit.category,
                      isDark,
                    );
                    final stripeColor = isDone ? doneGreen : catColor;
                    final weeklyProgress = habit.targetPerWeek == 0
                        ? 0.0
                        : (weeklyCount / habit.targetPerWeek).clamp(0.0, 1.0);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Material(
                          color: isDone
                              ? (isDark
                                    ? const Color(0xFF122119)
                                    : const Color(0xFFF0FDF4))
                              : cardSurface,
                          child: InkWell(
                            onTap: () => Navigator.pushNamed(
                              context,
                              '/habit-detail',
                              arguments: habit,
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                border: Border(
                                  left: BorderSide(
                                    color: stripeColor,
                                    width: 4,
                                  ),
                                  top: BorderSide(color: hairline),
                                  right: BorderSide(color: hairline),
                                  bottom: BorderSide(color: hairline),
                                ),
                              ),
                              padding: const EdgeInsets.fromLTRB(
                                12,
                                12,
                                14,
                                12,
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        isDone
                                            ? Icons.check_circle_rounded
                                            : catIcon,
                                        size: 20,
                                        color: stripeColor,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              habit.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.titleMedium
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                            Text(
                                              '$weeklyCount/${habit.targetPerWeek}x · ${habit.durationMinutes ?? 20} mnt · $streak hr',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.labelMedium
                                                  ?.copyWith(
                                                    color: theme
                                                        .colorScheme
                                                        .onSurfaceVariant,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Edit',
                                        visualDensity: VisualDensity.compact,
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          size: 18,
                                        ),
                                        onPressed: () => Navigator.pushNamed(
                                          context,
                                          '/habit-form',
                                          arguments: habit,
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      _CheckActionPill(
                                        isDone: isDone,
                                        accent: catColor,
                                        doneColor: doneGreen,
                                        onTap: isDone
                                            ? null
                                            : () => _completeHabitToday(
                                                habit,
                                                isDone,
                                              ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: LinearProgressIndicator(
                                      value: weeklyProgress,
                                      minHeight: 4,
                                      backgroundColor: isDark
                                          ? const Color(0xFF252B36)
                                          : const Color(0xFFE6E3DF),
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        stripeColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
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
    );
  }
}

class _SolidHeroBanner extends StatelessWidget {
  static const Color _brandOrange = Color(0xFFFC4C02);
  static const Color _deepOrange = Color(0xFFC23600);

  final double completionRatio;
  final int completedCount;
  final int totalHabits;
  final Future<QuoteModel> quoteFuture;
  final bool isPostingFavorite;
  final Set<String> favoriteQuoteKeys;
  final String Function(QuoteModel quote) quoteKeyBuilder;
  final VoidCallback onRefreshQuote;
  final Future<void> Function(QuoteModel quote) onSendFavoriteQuote;
  final Future<QuoteModel?> Function() loadCachedQuote;

  const _SolidHeroBanner({
    required this.completionRatio,
    required this.completedCount,
    required this.totalHabits,
    required this.quoteFuture,
    required this.isPostingFavorite,
    required this.favoriteQuoteKeys,
    required this.quoteKeyBuilder,
    required this.onRefreshQuote,
    required this.onSendFavoriteQuote,
    required this.loadCachedQuote,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (completionRatio * 100).round();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_brandOrange, _deepOrange],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PROGRES HARIAN',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.78),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Progres Kebiasaan',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$completedCount dari $totalHabits kebiasaan selesai',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.88),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 74,
                height: 74,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: completionRatio,
                      strokeWidth: 7,
                      backgroundColor: Colors.white.withValues(alpha: 0.22),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Colors.white,
                      ),
                    ),
                    Center(
                      child: Text(
                        '$pct%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 17,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _HeroQuotePill(
            quoteFuture: quoteFuture,
            isPostingFavorite: isPostingFavorite,
            favoriteQuoteKeys: favoriteQuoteKeys,
            quoteKeyBuilder: quoteKeyBuilder,
            onRefresh: onRefreshQuote,
            onSendFavorite: onSendFavoriteQuote,
            loadCachedQuote: loadCachedQuote,
          ),
        ],
      ),
    );
  }
}

class _HeroQuotePill extends StatelessWidget {
  final Future<QuoteModel> quoteFuture;
  final bool isPostingFavorite;
  final Set<String> favoriteQuoteKeys;
  final String Function(QuoteModel quote) quoteKeyBuilder;
  final VoidCallback onRefresh;
  final Future<void> Function(QuoteModel quote) onSendFavorite;
  final Future<QuoteModel?> Function() loadCachedQuote;

  static const List<(String quote, String author)> _idQuotes = [
    (
      'Perbaikan kecil setiap hari menumpuk menjadi hasil yang besar.',
      'Muhammad Ali',
    ),
    ('Konsistensi lebih penting daripada kesempurnaan.', 'KebiasaanKu'),
    ('Mulailah dari langkah kecil hari ini.', 'KebiasaanKu'),
    ('Disiplin adalah jembatan antara tujuan dan pencapaian.', 'Jim Rohn'),
  ];

  const _HeroQuotePill({
    required this.quoteFuture,
    required this.isPostingFavorite,
    required this.favoriteQuoteKeys,
    required this.quoteKeyBuilder,
    required this.onRefresh,
    required this.onSendFavorite,
    required this.loadCachedQuote,
  });

  (String quote, String author) _resolve(QuoteModel? raw) {
    final cleaned = (raw?.quote ?? '').trim();
    if (cleaned.isEmpty) return _idQuotes.first;
    final lower = cleaned.toLowerCase();
    const markers = ['yang ', 'dan ', 'untuk ', 'konsistensi', 'kebiasaan'];
    if (markers.any((m) => lower.contains(m))) {
      final author = (raw?.author ?? '').trim();
      return (cleaned, author.isEmpty ? 'KebiasaanKu' : author);
    }
    final hash = cleaned.codeUnits.fold<int>(
      0,
      (acc, c) => (acc + c) & 0x7fffffff,
    );
    final picked = _idQuotes[hash % _idQuotes.length];
    final author = (raw?.author ?? '').trim();
    return (picked.$1, author.isEmpty ? picked.$2 : author);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
      ),
      child: FutureBuilder<QuoteModel>(
        future: quoteFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SizedBox(
              height: 20,
              child: Center(
                child: LinearProgressIndicator(
                  minHeight: 2,
                  color: Colors.white,
                  backgroundColor: Colors.white24,
                ),
              ),
            );
          }

          final raw = snapshot.hasError ? null : snapshot.data;
          final resolved = _resolve(raw);
          final model = QuoteModel(
            id: raw?.id ?? 0,
            quote: resolved.$1,
            author: resolved.$2,
          );
          final isLiked = favoriteQuoteKeys.contains(quoteKeyBuilder(model));

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.format_quote_rounded,
                  size: 18,
                  color: Colors.white.withValues(alpha: 0.92),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      resolved.$1,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      softWrap: true,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      resolved.$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.82),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    padding: EdgeInsets.zero,
                    onPressed: onRefresh,
                    icon: const Icon(
                      Icons.refresh_rounded,
                      size: 17,
                      color: Colors.white,
                    ),
                    tooltip: 'Ganti kutipan',
                  ),
                  _AnimatedHeartButton(
                    isLiked: isLiked,
                    isLoading: isPostingFavorite,
                    onPressed: () => onSendFavorite(model),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AnimatedHeartButton extends StatefulWidget {
  final bool isLiked;
  final bool isLoading;
  final VoidCallback? onPressed;

  const _AnimatedHeartButton({
    required this.isLiked,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  State<_AnimatedHeartButton> createState() => _AnimatedHeartButtonState();
}

class _AnimatedHeartButtonState extends State<_AnimatedHeartButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  );
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 1.34,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 45,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.34,
        end: 0.90,
      ).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 25,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 0.90,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 30,
    ),
  ]).animate(_controller);

  @override
  void didUpdateWidget(covariant _AnimatedHeartButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isLiked != widget.isLiked && widget.isLiked) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isLoading) {
      return const SizedBox(
        width: 32,
        height: 32,
        child: Center(
          child: SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          ),
        ),
      );
    }

    return IconButton(
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      padding: EdgeInsets.zero,
      tooltip: widget.isLiked ? 'Sudah difavoritkan' : 'Favoritkan',
      onPressed: () {
        HapticFeedback.lightImpact();
        _controller.forward(from: 0);
        widget.onPressed?.call();
      },
      icon: ScaleTransition(
        scale: _scale,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: Icon(
            widget.isLiked
                ? Icons.favorite_rounded
                : Icons.favorite_border_rounded,
            key: ValueKey(widget.isLiked),
            size: 18,
            color: widget.isLiked ? const Color(0xFFFFE4E6) : Colors.white,
          ),
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ChoiceChip(
      showCheckmark: false,
      backgroundColor: isDark ? const Color(0xFF151921) : Colors.white,
      label: Text(label),
      selected: selected,
      selectedColor: color.withValues(alpha: isDark ? 0.22 : 0.14),
      side: BorderSide(
        color: selected
            ? color.withValues(alpha: isDark ? 0.70 : 0.90)
            : (isDark ? const Color(0xFF252B36) : const Color(0xFFE6E3DF)),
      ),
      labelStyle: TextStyle(
        fontWeight: FontWeight.w700,
        color: selected ? color : Theme.of(context).colorScheme.onSurface,
      ),
      onSelected: (_) => onTap(),
    );
  }
}

class _CheckActionPill extends StatelessWidget {
  final bool isDone;
  final Color accent;
  final Color doneColor;
  final VoidCallback? onTap;

  const _CheckActionPill({
    required this.isDone,
    required this.accent,
    required this.doneColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDone ? doneColor : accent;

    return Material(
      color: fg.withValues(alpha: isDone ? (isDark ? 0.20 : 0.14) : 0.12),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isDone
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 15,
                color: fg,
              ),
              const SizedBox(width: 4),
              Text(
                isDone ? 'Selesai' : 'Check-in',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
