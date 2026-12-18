import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/habit_log_model.dart';
import '../models/habit_model.dart';
import '../services/firebase_service.dart';
import '../state/habit_provider.dart';

/// Halaman detail kebiasaan yang menerima object model [HabitModel]
/// via Navigator arguments, menampilkan streak, progres mingguan,
/// serta riwayat log realtime (StreamBuilder saat Firebase aktif / SQLite lokal).
class HabitDetailPage extends StatelessWidget {
  final HabitModel? habit;

  const HabitDetailPage({super.key, this.habit});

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
          Text(
            'Riwayat Check-in',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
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
                return _LogsList(logs: logs);
              },
            )
          else
            _LogsList(logs: habitProvider.getLogsForHabit(latestHabit.id)),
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

  const _LogsList({required this.logs});

  @override
  Widget build(BuildContext context) {
    if (logs.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('Belum ada riwayat check-in untuk kebiasaan ini.'),
        ),
      );
    }

    return Column(
      children: logs
          .map(
            (log) => Card(
              child: ListTile(
                leading: Icon(
                  log.isCompleted
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: log.isCompleted ? Colors.green : null,
                ),
                title: Text('Tanggal: ${log.logDate}'),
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
