import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/habit_provider.dart';
import '../widget/daily_line_progress_chart.dart';

class StatsStreakPage extends StatelessWidget {
  const StatsStreakPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Statistik & Streak')),
      body: Consumer<HabitProvider>(
        builder: (context, habitProvider, _) {
          final weeklyStats = habitProvider.getWeeklyStats();
          final values = weeklyStats.map((item) => item.percentage).toList();
          final labels = weeklyStats.map((item) => item.dayLabel).toList();
          final overallStreak = habitProvider.currentStreak;
          final bestStreak = habitProvider.bestHabitStreak;
          final weeklyPct = habitProvider.weeklyTargetCompletionPercentage
              .toStringAsFixed(0);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.local_fire_department,
                    color: Color(0xFFFC4C02),
                  ),
                  title: const Text('Streak Beruntun'),
                  subtitle: Text(
                    'Rekor kebiasaan terbaik: $bestStreak hari',
                  ),
                  trailing: Text(
                    '$overallStreak Hari',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.pie_chart,
                    color: Color(0xFFFC4C02),
                  ),
                  title: const Text('Ketercapaian Target Mingguan'),
                  subtitle: const Text(
                    'Total centang 7 hari terakhir vs target per minggu',
                  ),
                  trailing: Text(
                    '$weeklyPct%',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              DailyLineProgressChart(
                values: values,
                labels: labels,
                maxValue: 100,
                unitSuffix: '%',
              ),
              const SizedBox(height: 16),
              Text(
                'Progres Per Kebiasaan (7 Hari Terakhir)',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              if (habitProvider.habits.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Belum ada kebiasaan untuk dihitung.'),
                  ),
                )
              else
                ...habitProvider.habits.map((habit) {
                  final count = habitProvider.getHabitWeeklyCount(habit.id);
                  final streak = habitProvider.getHabitStreak(habit.id);
                  final progress = habit.targetPerWeek == 0
                      ? 0.0
                      : (count / habit.targetPerWeek).clamp(0.0, 1.0);

                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  habit.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                '$count/${habit.targetPerWeek} • Streak $streak hr',
                                style: Theme.of(context).textTheme.labelMedium,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(
                            value: progress,
                            minHeight: 7,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}
