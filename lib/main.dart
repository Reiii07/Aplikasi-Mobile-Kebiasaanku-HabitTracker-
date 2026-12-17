import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'state/app_settings_provider.dart';
import 'pages/login_page.dart';
import 'pages/register_page.dart';
import 'pages/home_habit_page.dart';
import 'pages/habit_form_page.dart';
import 'pages/stats_streak_page.dart';
import 'pages/settings_page.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppSettingsProvider()),
      ],
      child: const KebiasaanKuApp(),
    ),
  );
}

class KebiasaanKuApp extends StatelessWidget {
  const KebiasaanKuApp({super.key});

  @override
  Widget build(BuildContext context) {
    final isDarkMode = context.select<AppSettingsProvider, bool>(
      (provider) => provider.isDarkMode,
    );

    return MaterialApp(
      title: 'KebiasaanKu',
      debugShowCheckedModeBanner: false,
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      initialRoute: '/home',
      routes: {
        '/login': (_) => const LoginPage(),
        '/register': (_) => const RegisterPage(),
        '/home': (_) => const HomeHabitPage(),
        '/habit-form': (_) => const HabitFormPage(),
        '/stats': (_) => const StatsStreakPage(),
        '/settings': (_) => const SettingsPage(),
      },
    );
  }
}