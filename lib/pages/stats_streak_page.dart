import 'package:flutter/material.dart';
import '../widget/daily_line_progress_chart.dart';

class _DailyStatItem {
  final String day;
  final double percentValue;
  final String label;

  const _DailyStatItem({
    required this.day,
    required this.percentValue,
    required this.label,
  });
}

class StatsStreakPage extends StatelessWidget {
  const StatsStreakPage({super.key});

  static const List<_DailyStatItem> _weeklyProgress = [
    _DailyStatItem(day: 'Sen', percentValue: 100, label: '100%'),
    _DailyStatItem(day: 'Sel', percentValue: 50, label: '50%'),
    _DailyStatItem(day: 'Rab', percentValue: 100, label: '100%'),
    _DailyStatItem(day: 'Kam', percentValue: 50, label: '50%'),
    _DailyStatItem(day: 'Jum', percentValue: 100, label: '100%'),
    _DailyStatItem(day: 'Sab', percentValue: 50, label: '50%'),
    _DailyStatItem(day: 'Min', percentValue: 80, label: '80%'),
  ];

  @override
  Widget build(BuildContext context) {
    final values = _weeklyProgress.map((item) => item.percentValue).toList();
    final labels = _weeklyProgress.map((item) => item.day).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Statistik & Streak')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Card(
            child: ListTile(
              leading: Icon(Icons.local_fire_department),
              title: Text('Streak Beruntun'),
              subtitle: Text('Hari berturut-turut menyelesaikan kebiasaan'),
              trailing: Text('4 Hari'),
            ),
          ),
          const SizedBox(height: 10),
          const Card(
            child: ListTile(
              leading: Icon(Icons.pie_chart),
              title: Text('Statistik Mingguan'),
              subtitle: Text('Persentase ketercapaian target mingguan'),
              trailing: Text('75%'),
            ),
          ),
          const SizedBox(height: 16),
          DailyLineProgressChart(
            values: values,
            labels: labels,
            maxValue: 100,
            unitSuffix: '%',
          ),
        ],
      ),
    );
  }
}