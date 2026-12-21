import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'auth_gate.dart';
import 'firebase_options.dart';
import 'pages/daily_logs_page.dart';
import 'pages/habit_detail_page.dart';
import 'pages/habit_form_page.dart';
import 'pages/home_habit_page.dart';
import 'pages/login_page.dart';
import 'pages/register_page.dart';
import 'pages/settings_page.dart';
import 'pages/stats_streak_page.dart';
import 'services/firebase_service.dart';
import 'state/app_settings_provider.dart';
import 'state/auth_provider.dart';
import 'state/habit_provider.dart';

final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  } catch (e, st) {
    // Aplikasi tetap berjalan dalam mode offline-first SQLite lokal,
    // tapi error Firebase dicetak supaya mudah dilacak.
    debugPrint('Firebase gagal diinisialisasi: $e');
    debugPrint('$st');
  }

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
  final Widget? home;
  final String? initialRoute;

  const KebiasaanKuApp({super.key, this.home, this.initialRoute});

  @override
  Widget build(BuildContext context) {
    final isDark = context.select<AppSettingsProvider, bool>(
      (s) => s.isDarkMode,
    );
    const stravaOrange = Color(0xFFFC4C02);

    return MaterialApp(
      scaffoldMessengerKey: rootScaffoldMessengerKey,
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
        scaffoldBackgroundColor: const Color(0xFFF7F8FA),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF7F8FA),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFFE5E7EB)),
          ),
        ),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: stravaOrange,
          primary: stravaOrange,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        cardTheme: CardThemeData(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
          ),
        ),
      ),
      home: initialRoute == null ? (home ?? const AuthGate()) : null,
      initialRoute: initialRoute,
      routes: {
        '/gate': (_) => const AuthGate(),
        '/login': (_) => const LoginPage(),
        '/register': (_) => const RegisterPage(),
        '/home': (_) => const HomeHabitPage(),
        '/habit-form': (_) => const HabitFormPage(),
        '/habit-detail': (_) => const HabitDetailPage(),
        '/daily-logs': (_) => const DailyLogsPage(),
        '/stats': (_) => const StatsStreakPage(),
        '/settings': (_) => const SettingsPage(),
      },
    );
  }
}