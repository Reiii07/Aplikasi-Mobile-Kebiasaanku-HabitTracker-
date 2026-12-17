import 'package:flutter/material.dart';

class StatsStreakPage extends StatelessWidget {
  const StatsStreakPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Statistik & Streak')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          Card(
            child: ListTile(
              leading: Icon(Icons.local_fire_department),
              title: Text('Streak Beruntun'),
              subtitle: Text('Hari berturut-turut menyelesaikan kebiasaan'),
              trailing: Text('4 Hari'),
            ),
          ),
          SizedBox(height: 10),
          Card(
            child: ListTile(
              leading: Icon(Icons.pie_chart),
              title: Text('Statistik Mingguan'),
              subtitle: Text('Persentase ketercapaian target mingguan'),
              trailing: Text('75%'),
            ),
          ),
        ],
      ),
    );
  }
}