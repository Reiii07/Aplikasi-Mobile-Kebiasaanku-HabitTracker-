import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'pages/habit_form_page.dart';
import 'pages/home_habit_page.dart';
import 'pages/login_page.dart';
import 'pages/register_page.dart';
import 'pages/settings_page.dart';
import 'pages/stats_streak_page.dart';
import 'state/app_settings_provider.dart';
import 'state/auth_provider.dart';
import 'state/habit_provider.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppSettingsProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => HabitProvider()),
      ],
      child: const KebiasaanKuApp(),
    ),
  );
}

class KebiasaanKuApp extends StatelessWidget {
  const KebiasaanKuApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsProvider>();
    final isDark = _readDarkMode(settings);
    const stravaOrange = Color(0xFFFC4C02);

    return MaterialApp(
      title: 'KebiasaanKu',
      debugShowCheckedModeBanner: false,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: stravaOrange,
          primary: stravaOrange,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF6F7F9),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: stravaOrange,
          primary: stravaOrange,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      initialRoute: '/login',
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

  bool _readDarkMode(AppSettingsProvider settings) {
    try {
      final dynamic s = settings;
      if (s.isDarkMode is bool) return s.isDarkMode as bool;
      if (s.darkMode is bool) return s.darkMode as bool;
    } catch (_) {}
    return false;
  }
}