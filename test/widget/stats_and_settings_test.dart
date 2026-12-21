import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kebiasaanku/models/habit_model.dart';
import 'package:kebiasaanku/pages/daily_logs_page.dart';
import 'package:kebiasaanku/pages/habit_detail_page.dart';
import 'package:kebiasaanku/pages/settings_page.dart';
import 'package:kebiasaanku/pages/stats_streak_page.dart';
import 'package:kebiasaanku/state/app_settings_provider.dart';
import 'package:kebiasaanku/state/auth_provider.dart';
import 'package:kebiasaanku/state/habit_provider.dart';
import 'package:kebiasaanku/widget/daily_line_progress_chart.dart';
import 'package:provider/provider.dart';

import '../helpers/fake_services.dart';

void main() {
  testWidgets('StatsStreakPage displays streak, weekly chart, and habit progress', (
    WidgetTester tester,
  ) async {
    final habitProvider = HabitProvider(
      habitService: FakeHabitService(),
      quoteService: FakeQuoteService(),
    );
    await habitProvider.loadInitialData(userId: 'u1');

    await tester.pumpWidget(
      ChangeNotifierProvider<HabitProvider>.value(
        value: habitProvider,
        child: const MaterialApp(home: StatsStreakPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Streak Beruntun'), findsOneWidget);
    expect(find.text('Ketercapaian Target Mingguan'), findsOneWidget);
    expect(find.byType(DailyLineProgressChart), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Belajar Rutin'), 200);
    expect(find.text('Belajar Rutin'), findsOneWidget);
  });

  testWidgets('SettingsPage toggles dark mode and daily reminder preferences', (
    WidgetTester tester,
  ) async {
    final fakePrefs = FakePrefsHelper();
    final settings = AppSettingsProvider(
      prefsHelper: fakePrefs,
      firebaseService: FakeFirebaseService(),
    );
    await settings.loadSettings();

    final habitProvider = HabitProvider(
      habitService: FakeHabitService(),
      quoteService: FakeQuoteService(),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppSettingsProvider>.value(value: settings),
          ChangeNotifierProvider(
            create: (_) => AuthProvider(authService: FakeAuthService()),
          ),
          ChangeNotifierProvider<HabitProvider>.value(value: habitProvider),
        ],
        child: const MaterialApp(home: SettingsPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mode Gelap'));
    await tester.pumpAndSettle();
    expect(settings.isDarkMode, isTrue);
    expect(fakePrefs.darkMode, isTrue);

    await tester.tap(find.text('Pengingat Harian (FCM)'));
    await tester.pumpAndSettle();
    expect(settings.isReminderActive, isFalse);
  });

  testWidgets('HabitDetailPage receives HabitModel and toggles completion', (
    WidgetTester tester,
  ) async {
    final habit = HabitModel(
      id: 'h1',
      userId: 'u1',
      title: 'Belajar Rutin',
      category: 'Belajar',
      targetPerWeek: 5,
      durationMinutes: 45,
      reminderTime: '19:30',
    );
    final habitProvider = HabitProvider(
      habitService: FakeHabitService(initialHabits: [habit]),
      quoteService: FakeQuoteService(),
    );
    await habitProvider.loadInitialData(userId: 'u1', seedIfEmpty: false);

    await tester.pumpWidget(
      ChangeNotifierProvider<HabitProvider>.value(
        value: habitProvider,
        child: MaterialApp(home: HabitDetailPage(habit: habit)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belajar Rutin'), findsOneWidget);
    await tester.tap(find.text('Tandai Selesai Hari Ini'));
    await tester.pumpAndSettle();

    expect(find.text('Batalkan Selesai Hari Ini'), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);

    await tester.tap(find.text('Batalkan Selesai Hari Ini'));
    await tester.pumpAndSettle();

    expect(find.text('Belum selesai'), findsOneWidget);
  });

  testWidgets('DailyLogsPage displays selected date and toggles selesai/belum selesai', (
    WidgetTester tester,
  ) async {
    final habitProvider = HabitProvider(
      habitService: FakeHabitService(),
      quoteService: FakeQuoteService(),
    );
    final testDate = DateTime(2026, 12, 21);
    await habitProvider.loadInitialData(userId: 'u1');

    await tester.pumpWidget(
      ChangeNotifierProvider<HabitProvider>.value(
        value: habitProvider,
        child: MaterialApp(home: DailyLogsPage(initialDate: testDate)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2026-12-21'), findsOneWidget);
    expect(find.text('Status: Belum selesai'), findsNWidgets(2));

    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();

    expect(find.text('Status: Selesai'), findsOneWidget);
    expect(find.text('Status: Belum selesai'), findsOneWidget);
  });
}
