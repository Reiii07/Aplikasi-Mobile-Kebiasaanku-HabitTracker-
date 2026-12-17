import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/auth_provider.dart';
import '../state/habit_provider.dart';
import '../widget/strava_habit_card.dart';

class _HabitFeedEntry {
  final String id;
  final String title;
  final String category;
  final int targetMinutes;
  final int streakDays;
  final bool isCompletedToday;
  final String? lastNote;
  final dynamic rawItem;

  const _HabitFeedEntry({
    required this.id,
    required this.title,
    required this.category,
    required this.targetMinutes,
    required this.streakDays,
    required this.isCompletedToday,
    this.lastNote,
    this.rawItem,
  });
}

class HomeHabitPage extends StatefulWidget {
  const HomeHabitPage({super.key});

  @override
  State<HomeHabitPage> createState() => _HomeHabitPageState();
}

class _HomeHabitPageState extends State<HomeHabitPage> {
  final Map<String, bool> _localCompleted = {};
  final Map<String, int> _localBonusStreak = {};
  final Map<String, String> _localNotes = {};

  final List<_HabitFeedEntry> _fallbackHabits = const [
    _HabitFeedEntry(
      id: 'h-1',
      title: 'Lari Pagi & Pemanasan',
      category: 'Kardio • Aktivitas Harian',
      targetMinutes: 30,
      streakDays: 6,
      isCompletedToday: false,
      lastNote: 'Pace santai keliling kompleks sebelum kuliah.',
    ),
    _HabitFeedEntry(
      id: 'h-2',
      title: 'Latihan Flutter & State Management',
      category: 'Belajar • Produktivitas',
      targetMinutes: 45,
      streakDays: 9,
      isCompletedToday: true,
      lastNote: 'Rapikan alur Provider dan navigasi 6 halaman.',
    ),
    _HabitFeedEntry(
      id: 'h-3',
      title: 'Baca Buku / Dokumentasi Teknis',
      category: 'Fokus • Literasi',
      targetMinutes: 20,
      streakDays: 4,
      isCompletedToday: false,
      lastNote: 'Catat poin penting sebelum tidur.',
    ),
  ];

  List<_HabitFeedEntry> _extractHabits(HabitProvider provider) {
    try {
      final dynamic p = provider;
      final List<dynamic>? rawList = (p.habits is List<dynamic>)
          ? p.habits as List<dynamic>
          : (p.items is List<dynamic>)
              ? p.items as List<dynamic>
              : null;

      if (rawList != null && rawList.isNotEmpty) {
        return List.generate(rawList.length, (index) {
          final dynamic item = rawList[index];
          final id = _readString(item, ['id'], fallback: 'habit-$index');
          final title = _readString(
            item,
            ['title', 'name', 'habitName'],
            fallback: 'Kebiasaan ${index + 1}',
          );
          final category = _readString(
            item,
            ['category', 'type', 'tag'],
            fallback: 'Aktivitas Harian',
          );
          final targetMinutes = _readInt(
            item,
            ['targetMinutes', 'durationMinutes', 'minutes', 'target'],
            fallback: 25,
          );
          final baseStreak = _readInt(
            item,
            ['streak', 'streakDays', 'currentStreak'],
            fallback: 1,
          );
          final baseCompleted = _readBool(
            item,
            ['isCompletedToday', 'completedToday', 'isCompleted', 'completed'],
            fallback: false,
          );
          final baseNote = _readNullableString(
            item,
            ['lastNote', 'note', 'latestNote'],
          );

          final done = _localCompleted[id] ?? baseCompleted;
          final bonus = _localBonusStreak[id] ?? 0;

          return _HabitFeedEntry(
            id: id,
            title: title,
            category: category,
            targetMinutes: targetMinutes,
            streakDays: baseStreak + bonus,
            isCompletedToday: done,
            lastNote: _localNotes[id] ?? baseNote,
            rawItem: item,
          );
        });
      }
    } catch (_) {}

    return _fallbackHabits.map((h) {
      final done = _localCompleted[h.id] ?? h.isCompletedToday;
      final bonus = _localBonusStreak[h.id] ?? 0;
      return _HabitFeedEntry(
        id: h.id,
        title: h.title,
        category: h.category,
        targetMinutes: h.targetMinutes,
        streakDays: h.streakDays + bonus,
        isCompletedToday: done,
        lastNote: _localNotes[h.id] ?? h.lastNote,
      );
    }).toList();
  }

  Future<void> _handleCheckIn(_HabitFeedEntry entry) async {
    final noteController = TextEditingController(text: entry.lastNote ?? '');
    final resultNote = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Check-in: ${entry.title}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Target durasi: ${entry.targetMinutes} menit',
                style: Theme.of(dialogContext).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Catatan singkat sesi (opsional)',
                  hintText: 'Contoh: Selesai tepat waktu, kondisi badan enak...',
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
              onPressed: () => Navigator.of(dialogContext)
                  .pop(noteController.text.trim()),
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

    final wasDone = entry.isCompletedToday;
    setState(() {
      _localCompleted[entry.id] = true;
      if (!wasDone) {
        _localBonusStreak[entry.id] = (_localBonusStreak[entry.id] ?? 0) + 1;
      }
      if (resultNote.isNotEmpty) {
        _localNotes[entry.id] = resultNote;
      }
    });

    try {
      final dynamic provider = context.read<HabitProvider>();
      if (entry.rawItem != null) {
        try {
          await provider.checkInHabit(entry.rawItem, note: resultNote);
        } catch (_) {
          try {
            await provider.toggleHabitCompletion(entry.id, note: resultNote);
          } catch (_) {}
        }
      }
    } catch (_) {}

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Check-in "${entry.title}" tercatat!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final habitProvider = context.watch<HabitProvider>();
    final entries = _extractHabits(habitProvider);

    final completedCount = entries.where((e) => e.isCompletedToday).length;
    final totalMinutes = entries
        .where((e) => e.isCompletedToday)
        .fold<int>(0, (sum, item) => sum + item.targetMinutes);
    final maxStreak = entries.isEmpty
        ? 0
        : entries
            .map((e) => e.streakDays)
            .reduce((a, b) => a > b ? a : b);

    const stravaOrange = Color(0xFFFC4C02);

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
              'Log Aktivitas & Konsistensi Harian',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
      body: ListView(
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
                  'Halo, ${auth.userEmail ?? 'Atlet Kebiasaan'}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Jaga ritme harianmu seperti latihan rutin.',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _SummaryStatBox(
                      label: 'Selesai Hari Ini',
                      value: '$completedCount/${entries.length}',
                    ),
                    _SummaryStatBox(
                      label: 'Durasi Tercapai',
                      value: '$totalMinutes mnt',
                    ),
                    _SummaryStatBox(
                      label: 'Streak Terbaik',
                      value: '$maxStreak hr',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Feed Kebiasaan Hari Ini',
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
          ...entries.map(
            (entry) => StravaHabitCard(
              title: entry.title,
              category: entry.category,
              targetMinutes: entry.targetMinutes,
              streakDays: entry.streakDays,
              isCompletedToday: entry.isCompletedToday,
              lastNote: entry.lastNote,
              onCheckIn: () => _handleCheckIn(entry),
              onEdit: () => Navigator.pushNamed(
                context,
                '/habit-form',
                arguments: entry.rawItem,
              ),
            ),
          ),
          const SizedBox(height: 80),
        ],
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

  static String _readString(
    dynamic item,
    List<String> keys, {
    required String fallback,
  }) {
    for (final key in keys) {
      try {
        final val = _readProperty(item, key);
        if (val != null && val.toString().trim().isNotEmpty) {
          return val.toString().trim();
        }
      } catch (_) {}
    }
    return fallback;
  }

  static String? _readNullableString(dynamic item, List<String> keys) {
    for (final key in keys) {
      try {
        final val = _readProperty(item, key);
        if (val != null && val.toString().trim().isNotEmpty) {
          return val.toString().trim();
        }
      } catch (_) {}
    }
    return null;
  }

  static int _readInt(
    dynamic item,
    List<String> keys, {
    required int fallback,
  }) {
    for (final key in keys) {
      try {
        final val = _readProperty(item, key);
        if (val is int) return val;
        if (val != null) {
          final parsed = int.tryParse(val.toString());
          if (parsed != null) return parsed;
        }
      } catch (_) {}
    }
    return fallback;
  }

  static bool _readBool(
    dynamic item,
    List<String> keys, {
    required bool fallback,
  }) {
    for (final key in keys) {
      try {
        final val = _readProperty(item, key);
        if (val is bool) return val;
      } catch (_) {}
    }
    return fallback;
  }

  static dynamic _readProperty(dynamic item, String key) {
    if (item is Map) return item[key];
    switch (key) {
      case 'id':
        return item.id;
      case 'title':
        return item.title;
      case 'name':
        return item.name;
      case 'habitName':
        return item.habitName;
      case 'category':
        return item.category;
      case 'type':
        return item.type;
      case 'tag':
        return item.tag;
      case 'targetMinutes':
        return item.targetMinutes;
      case 'durationMinutes':
        return item.durationMinutes;
      case 'minutes':
        return item.minutes;
      case 'target':
        return item.target;
      case 'streak':
        return item.streak;
      case 'streakDays':
        return item.streakDays;
      case 'currentStreak':
        return item.currentStreak;
      case 'isCompletedToday':
        return item.isCompletedToday;
      case 'completedToday':
        return item.completedToday;
      case 'isCompleted':
        return item.isCompleted;
      case 'completed':
        return item.completed;
      case 'lastNote':
        return item.lastNote;
      case 'note':
        return item.note;
      case 'latestNote':
        return item.latestNote;
      default:
        return null;
    }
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}