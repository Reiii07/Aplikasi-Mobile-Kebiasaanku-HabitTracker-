import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'auth_gate.dart';
import 'firebase_options.dart';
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

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  } catch (_) {
    // Jika DefaultFirebaseOptions belum diisi via `flutterfire configure`,
    // aplikasi tetap berjalan penuh dalam mode offline-first SQLite lokal.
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
      home: initialRoute == null ? (home ?? const AuthGate()) : null,
      initialRoute: initialRoute,
      routes: {
        '/gate': (_) => const AuthGate(),
        '/login': (_) => const LoginPage(),
        '/register': (_) => const RegisterPage(),
        '/home': (_) => const HomeHabitPage(),
        '/habit-form': (_) => const HabitFormPage(),
        '/habit-detail': (_) => const HabitDetailPage(),
        '/stats': (_) => const StatsStreakPage(),
        '/settings': (_) => const SettingsPage(),
      },
    );
  }
}
