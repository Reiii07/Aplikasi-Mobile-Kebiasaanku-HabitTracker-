import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
import 'auth_gate.dart';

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

  static const Color _brandOrange = Color(0xFFFC4C02);
  static const Color _lightBg = Color(0xFFF6F4F0);
  static const Color _lightSurface = Color(0xFFFFFFFF);
  static const Color _lightBorder = Color(0xFFE4E0D8);
  static const Color _darkBg = Color(0xFF121316);
  static const Color _darkSurface = Color(0xFF1A1C21);
  static const Color _darkBorder = Color(0xFF2C3039);

  ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final baseScheme = ColorScheme.fromSeed(
      seedColor: _brandOrange,
      primary: _brandOrange,
      brightness: brightness,
    );
    final colorScheme = baseScheme.copyWith(
      surface: isDark ? _darkSurface : _lightSurface,
      outlineVariant: isDark ? _darkBorder : _lightBorder,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: isDark ? _darkBg : _lightBg,
      appBarTheme: AppBarTheme(
        backgroundColor: isDark ? _darkBg : _lightBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: colorScheme.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF22252C) : const Color(0xFFFBF9F6),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _brandOrange, width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor:
            isDark ? const Color(0xFF272A32) : const Color(0xFF1F2328),
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.select<AppSettingsProvider, bool>(
      (s) => s.isDarkMode,
    );

    return MaterialApp(
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      title: 'KebiasaanKu',
      debugShowCheckedModeBanner: false,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      home: initialRoute == null ? (home ?? const AuthGate()) : null,
      initialRoute: initialRoute,
      routes: {
        '/gate': (_) => const AuthGate(),
        '/login': (_) => const LoginPage(),
        '/register': (_) => const RegisterPage(),
        '/home': (_) => const MainShellPage(initialIndex: 0),
        '/daily-logs': (_) => const MainShellPage(initialIndex: 1),
        '/stats': (_) => const MainShellPage(initialIndex: 2),
        '/settings': (_) => const MainShellPage(initialIndex: 3),
        '/habit-form': (_) => const HabitFormPage(),
        '/habit-detail': (_) => const HabitDetailPage(),
      },
    );
  }
}

class MainShellPage extends StatefulWidget {
  final int initialIndex;

  const MainShellPage({super.key, this.initialIndex = 0});

  static MainShellPageState? of(BuildContext context) {
    return context.findAncestorStateOfType<MainShellPageState>();
  }

  @override
  State<MainShellPage> createState() => MainShellPageState();
}

class MainShellPageState extends State<MainShellPage> {
  static const Color _brandOrange = Color(0xFFFC4C02);
  late int _navIndex;

  void selectTab(int index) {
    final next = index.clamp(0, 3);
    if (next == _navIndex) return;
    setState(() => _navIndex = next);
  }

  @override
  void initState() {
    super.initState();
    _navIndex = widget.initialIndex.clamp(0, 3);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardSurface = isDark ? const Color(0xFF151921) : Colors.white;
    final hairline = isDark ? const Color(0xFF252B36) : const Color(0xFFE6E3DF);

    return Scaffold(
      body: IndexedStack(
        index: _navIndex,
        children: [
          HomeHabitPage(onSelectTab: selectTab),
          const DailyLogsPage(),
          const StatsStreakPage(),
          const SettingsPage(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: cardSurface,
          border: Border(top: BorderSide(color: hairline)),
        ),
        child: NavigationBar(
          height: 66,
          elevation: 0,
          backgroundColor: Colors.transparent,
          selectedIndex: _navIndex,
          onDestinationSelected: selectTab,
          indicatorColor: _brandOrange.withValues(alpha: isDark ? 0.24 : 0.14),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.today_outlined),
              selectedIcon: Icon(Icons.today_rounded, color: _brandOrange),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.fact_check_outlined),
              selectedIcon: Icon(Icons.fact_check_rounded, color: _brandOrange),
              label: 'Catatan',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart_rounded, color: _brandOrange),
              label: 'Statistik',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings_rounded, color: _brandOrange),
              label: 'Setelan',
            ),
          ],
        ),
      ),
    );
  }
}