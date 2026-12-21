import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/habit_log_model.dart';
import '../models/habit_model.dart';
import '../services/firebase_service.dart';
import '../state/habit_provider.dart';

/// Halaman detail kebiasaan yang menerima object model [HabitModel]
/// via Navigator arguments, menampilkan streak, progres mingguan,
/// serta catatan harian (tanggal, selesai atau belum) secara realtime.
class HabitDetailPage extends StatelessWidget {
  final HabitModel? habit;

  const HabitDetailPage({super.key, this.habit});

  Future<void> _showDailyLogDialog(
    BuildContext context,
    HabitModel targetHabit, {
    DateTime? initialDate,
    bool initialCompleted = true,
    String initialNote = '',
  }) async {
    final now = DateTime.now();
    var selectedDate = initialDate ?? DateTime(now.year, now.month, now.day);
    var isCompleted = initialCompleted;
    final noteController = TextEditingController(text: initialNote);

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Catatan Harian'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.calendar_today_outlined),
                    title: const Text('Tanggal'),
                    subtitle: Text(HabitProvider.formatDate(selectedDate)),
                    trailing: TextButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: dialogContext,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(now.year + 1, 12, 31),
                        );
                        if (picked != null) {
                          setDialogState(() {
                            selectedDate = DateTime(
                              picked.year,
                              picked.month,
                              picked.day,
                            );
                          });
                        }
                      },
                      child: const Text('Ubah'),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(isCompleted ? 'Selesai' : 'Belum selesai'),
                    subtitle: const Text('Status pelaksanaan'),
                    value: isCompleted,
                    onChanged: (val) => setDialogState(() => isCompleted = val),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: noteController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Catatan (opsional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    final noteText = noteController.text.trim();
    WidgetsBinding.instance.addPostFrameCallback((_) => noteController.dispose());

    if (saved != true || !context.mounted) return;
    await context.read<HabitProvider>().toggleHabitCompletion(
      targetHabit,
      isCompleted: isCompleted,
      quickNote: noteText,
      date: selectedDate,
    );
  }

  @override
  Widget build(BuildContext context) {
    final routeArg = ModalRoute.of(context)?.settings.arguments;
    final passedHabit = habit ?? (routeArg is HabitModel ? routeArg : null);

    if (passedHabit == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Kebiasaan')),
        body: const Center(child: Text('Data kebiasaan tidak ditemukan.')),
      );
    }

    final habitProvider = context.watch<HabitProvider>();
    final latestHabit = habitProvider.habits.firstWhere(
      (h) => h.id == passedHabit.id,
      orElse: () => passedHabit,
    );

    final streak = habitProvider.getHabitStreak(latestHabit.id);
    final weeklyCount = habitProvider.getHabitWeeklyCount(latestHabit.id);
    final isDoneToday =
        habitProvider.todayLogs[latestHabit.id]?.isCompleted == true;
    final firebaseService = FirebaseService();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Kebiasaan'),
        actions: [
          IconButton(
            tooltip: 'Edit Kebiasaan',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.pushNamed(
              context,
              '/habit-form',
              arguments: latestHabit,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: Color(0x24FC4C02),
                        child: Icon(
                          Icons.local_fire_department,
                          color: Color(0xFFFC4C02),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              latestHabit.title,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              '${latestHabit.category} • Pengingat ${latestHabit.reminderTime}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _DetailMetric(
                        label: 'Streak Saat Ini',
                        value: '$streak hari',
                      ),
                      _DetailMetric(
                        label: 'Target Mingguan',
                        value: '$weeklyCount/${latestHabit.targetPerWeek}x',
                      ),
                      _DetailMetric(
                        label: 'Durasi',
                        value: '${latestHabit.durationMinutes ?? 20} mnt',
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  LinearProgressIndicator(
                    value: latestHabit.targetPerWeek == 0
                        ? 0
                        : (weeklyCount / latestHabit.targetPerWeek).clamp(
                            0.0,
                            1.0,
                          ),
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () async {
                        await context
                            .read<HabitProvider>()
                            .toggleHabitCompletion(
                              latestHabit,
                              isCompleted: !isDoneToday,
                            );
                      },
                      icon: Icon(
                        isDoneToday ? Icons.undo : Icons.check_circle_outline,
                      ),
                      label: Text(
                        isDoneToday
                            ? 'Batalkan Selesai Hari Ini'
                            : 'Tandai Selesai Hari Ini',
                      ),
                    ),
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
                'Catatan Harian',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              TextButton.icon(
                onPressed: () => _showDailyLogDialog(context, latestHabit),
                icon: const Icon(Icons.edit_calendar_outlined, size: 18),
                label: const Text('Catat Tanggal'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (firebaseService.isFirebaseReady)
            StreamBuilder<List<HabitLogModel>>(
              stream: firebaseService.watchHabitLogs(
                latestHabit.userId,
                habitId: latestHabit.id,
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }
                final logs =
                    snapshot.data ??
                    habitProvider.getLogsForHabit(latestHabit.id);
                final sorted = List<HabitLogModel>.from(logs)
                  ..sort((a, b) => b.logDate.compareTo(a.logDate));
                return _LogsList(
                  logs: sorted,
                  onTapLog: (log) => _showDailyLogDialog(
                    context,
                    latestHabit,
                    initialDate: DateTime.tryParse(log.logDate),
                    initialCompleted: log.isCompleted,
                    initialNote: log.quickNote,
                  ),
                );
              },
            )
          else
            _LogsList(
              logs: habitProvider.getLogsForHabit(latestHabit.id),
              onTapLog: (log) => _showDailyLogDialog(
                context,
                latestHabit,
                initialDate: DateTime.tryParse(log.logDate),
                initialCompleted: log.isCompleted,
                initialNote: log.quickNote,
              ),
            ),
        ],
      ),
    );
  }
}

class _DetailMetric extends StatelessWidget {
  final String label;
  final String value;

  const _DetailMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _LogsList extends StatelessWidget {
  final List<HabitLogModel> logs;
  final void Function(HabitLogModel log) onTapLog;

  const _LogsList({required this.logs, required this.onTapLog});

  @override
  Widget build(BuildContext context) {
    if (logs.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('Belum ada catatan harian untuk kebiasaan ini.'),
        ),
      );
    }

    return Column(
      children: logs
          .map(
            (log) => Card(
              child: ListTile(
                onTap: () => onTapLog(log),
                leading: Icon(
                  log.isCompleted
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: log.isCompleted ? Colors.green : Colors.orange,
                ),
                title: Row(
                  children: [
                    Expanded(child: Text('Tanggal: ${log.logDate}')),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: (log.isCompleted ? Colors.green : Colors.orange)
                            .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        log.isCompleted ? 'Selesai' : 'Belum selesai',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: log.isCompleted ? Colors.green : Colors.orange,
                        ),
                      ),
                    ),
                  ],
                ),
                subtitle: Text(
                  log.quickNote.isEmpty ? 'Tanpa catatan' : log.quickNote,
                ),
                trailing: Icon(
                  log.isSynced ? Icons.cloud_done_outlined : Icons.cloud_off,
                  size: 18,
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}
