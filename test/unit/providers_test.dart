import 'package:flutter_test/flutter_test.dart';
import 'package:kebiasaanku/models/habit_log_model.dart';
import 'package:kebiasaanku/models/habit_model.dart';
import 'package:kebiasaanku/state/app_settings_provider.dart';
import 'package:kebiasaanku/state/auth_provider.dart';
import 'package:kebiasaanku/state/habit_provider.dart';

import '../helpers/fake_services.dart';

void main() {
  group('Providers Unit Tests', () {
    test('HabitProvider calculates consecutive streak and weekly percentage', () async {
      final now = DateTime.now();
      final d0 = HabitProvider.formatDate(now);
      final d1 = HabitProvider.formatDate(now.subtract(const Duration(days: 1)));
      final d2 = HabitProvider.formatDate(now.subtract(const Duration(days: 2)));
      // Gap on day 3, log on day 4 should not extend streak past 3
      final d4 = HabitProvider.formatDate(now.subtract(const Duration(days: 4)));

      final habit = HabitModel(
        id: 'h1',
        userId: 'u1',
        title: 'Belajar Dart',
        targetPerWeek: 5,
        durationMinutes: 30,
        reminderTime: '20:00',
      );

      final fakeHabitService = FakeHabitService(
        initialHabits: [habit],
        initialLogs: [
          HabitLogModel(id: 'l0', habitId: 'h1', userId: 'u1', logDate: d0, isCompleted: true),
          HabitLogModel(id: 'l1', habitId: 'h1', userId: 'u1', logDate: d1, isCompleted: true),
          HabitLogModel(id: 'l2', habitId: 'h1', userId: 'u1', logDate: d2, isCompleted: true),
          HabitLogModel(id: 'l4', habitId: 'h1', userId: 'u1', logDate: d4, isCompleted: true),
        ],
      );

      final provider = HabitProvider(
        habitService: fakeHabitService,
        quoteService: FakeQuoteService(),
      );
      await provider.loadInitialData(userId: 'u1', seedIfEmpty: false);

      expect(provider.getHabitStreak('h1'), 3);
      expect(provider.currentStreak, 3);
      expect(provider.getHabitWeeklyCount('h1'), 4);
      expect(provider.weeklyTargetCompletionPercentage, closeTo(80.0, 0.01));
      expect(provider.getWeeklyStats().length, 7);
    });

    test('HabitProvider addOrUpdateHabit, toggleHabitCompletion, and syncNow work', () async {
      final fakeHabitService = FakeHabitService();
      final provider = HabitProvider(
        habitService: fakeHabitService,
        quoteService: FakeQuoteService(),
      );
      await provider.loadInitialData(userId: 'u1');

      final newHabit = HabitModel(
        id: 'h-new',
        userId: 'u1',
        title: 'Minum Air 2L',
        targetPerWeek: 7,
        durationMinutes: 5,
        reminderTime: '08:00',
      );
      await provider.addOrUpdateHabit(newHabit);
      expect(provider.habits.any((h) => h.id == 'h-new'), isTrue);

      await provider.toggleHabitCompletion(
        newHabit,
        isCompleted: true,
        quickNote: 'Botol pertama habis',
      );
      expect(provider.todayLogs['h-new']?.isCompleted, isTrue);
      expect(provider.pendingSyncCount, greaterThan(0));

      await provider.syncNow();
      expect(provider.pendingSyncCount, 0);
    });

    test('AuthProvider handles login, register, resetPassword, and logout', () async {
      final authProvider = AuthProvider(authService: FakeAuthService());

      final failLogin = await authProvider.login(
        email: 'unknown@mail.com',
        password: 'wrong',
      );
      expect(failLogin, isFalse);
      expect(authProvider.errorMessage, isNotNull);

      final regOk = await authProvider.register(
        email: 'baru@kebiasaanku.id',
        password: 'password123',
        displayName: 'Fiqri',
      );
      expect(regOk, isTrue);
      expect(authProvider.isLoggedIn, isTrue);
      expect(authProvider.userEmail, 'baru@kebiasaanku.id');
      expect(authProvider.displayName, 'Fiqri');

      await authProvider.logout();
      expect(authProvider.isLoggedIn, isFalse);

      final resetOk = await authProvider.resetPassword(
        email: 'baru@kebiasaanku.id',
        newPassword: 'newpassword123',
      );
      expect(resetOk, isTrue);

      final loginNew = await authProvider.login(
        email: 'baru@kebiasaanku.id',
        password: 'newpassword123',
      );
      expect(loginNew, isTrue);
    });

    test('AppSettingsProvider persists dark mode, reminder, and reminder time', () async {
      final fakePrefs = FakePrefsHelper()
        ..darkMode = true
        ..reminder = false
        ..defaultReminderTime = '08:30';

      final settings = AppSettingsProvider(
        prefsHelper: fakePrefs,
        firebaseService: FakeFirebaseService(),
      );
      await settings.loadSettings();

      expect(settings.isDarkMode, isTrue);
      expect(settings.isReminderActive, isFalse);
      expect(settings.defaultReminderTime, '08:30');

      await settings.toggleDarkMode(false);
      await settings.toggleReminder(true);
      await settings.setDefaultReminderTime('06:15');

      expect(fakePrefs.darkMode, isFalse);
      expect(fakePrefs.reminder, isTrue);
      expect(fakePrefs.defaultReminderTime, '06:15');
    });
  });
}
