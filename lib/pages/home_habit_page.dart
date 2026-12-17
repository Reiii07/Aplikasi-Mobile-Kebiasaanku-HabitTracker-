import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/habit_log_model.dart';
import '../models/habit_model.dart';
import '../state/app_settings_provider.dart';

class HomeHabitPage extends StatefulWidget {
  const HomeHabitPage({super.key});

  @override
  State<HomeHabitPage> createState() => _HomeHabitPageState();
}

class _HomeHabitPageState extends State<HomeHabitPage> {
  final List<HabitModel> _habits = [
    HabitModel(
      id: 'h1',
      userId: 'local-user',
      title: 'Belajar Flutter & Dart',
      targetPerWeek: 5,
      durationMinutes: 30,
      reminderTime: '20:00',
    ),
    HabitModel(
      id: 'h2',
      userId: 'local-user',
      title: 'Olahraga Ringan',
      targetPerWeek: 3,
      durationMinutes: 20,
      reminderTime: '06:30',
    ),
  ];

  final Map<String, HabitLogModel> _todayLogs = {};

  Future<void> _onToggleHabit(HabitModel habit, bool? value) async {
    if (value == true) {
      final controller = TextEditingController(
        text: _todayLogs[habit.id]?.quickNote ?? '',
      );
      final saved = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Selesai: ${habit.title}'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'Catatan singkat (opsional)',
              hintText: 'Contoh: Selesai 20 menit',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      );

      if (saved == true) {
        final todayStr = DateTime.now().toIso8601String().split('T').first;
        setState(() {
          _todayLogs[habit.id] = HabitLogModel(
            id: 'log_${habit.id}_$todayStr',
            habitId: habit.id,
            logDate: todayStr,
            isCompleted: true,
            quickNote: controller.text.trim(),
          );
        });
      }
    } else {
      setState(() {
        _todayLogs.remove(habit.id);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('KebiasaanKu'),
        actions: [
          IconButton(
            icon: const Icon(Icons.insights),
            tooltip: 'Statistik & Streak',
            onPressed: () => Navigator.pushNamed(context, '/stats'),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Pengaturan',
            onPressed: () => Navigator.pushNamed(context, '/settings'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kutipan Motivasi',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    '"Konsistensi kecil setiap hari mengalahkan usaha besar yang jarang dilakukan."',
                    style: TextStyle(fontStyle: FontStyle.italic),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '— KebiasaanKu',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Kebiasaan Hari Ini',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                settings.isReminderActive ? 'Pengingat Aktif' : 'Pengingat Off',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 8),
          ..._habits.map((habit) {
            final log = _todayLogs[habit.id];
            final isDone = log?.isCompleted ?? false;
            final note = log?.quickNote ?? '';

            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: Checkbox(
                  value: isDone,
                  onChanged: (val) => _onToggleHabit(habit, val),
                ),
                title: Text(
                  habit.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    decoration: isDone ? TextDecoration.lineThrough : null,
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Target: ${habit.targetPerWeek}x/minggu'
                      '${habit.durationMinutes != null ? ' • ${habit.durationMinutes} menit' : ''}'
                      ' • Jam ${habit.reminderTime}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (note.isNotEmpty)
                      Text(
                        'Catatan: $note',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () async {
                    final result = await Navigator.pushNamed(
                      context,
                      '/habit-form',
                      arguments: habit,
                    );
                    if (result is HabitModel) {
                      setState(() {
                        final idx = _habits.indexWhere((h) => h.id == result.id);
                        if (idx >= 0) {
                          _habits[idx] = result;
                        }
                      });
                    }
                  },
                ),
              ),
            );
          }),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.pushNamed(context, '/habit-form');
          if (result is HabitModel) {
            setState(() => _habits.add(result));
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
    );
  }
}