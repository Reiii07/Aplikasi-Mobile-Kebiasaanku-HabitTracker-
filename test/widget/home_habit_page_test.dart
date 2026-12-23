import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kebiasaanku/models/quote_model.dart';
import 'package:kebiasaanku/pages/home_habit_page.dart';
import 'package:kebiasaanku/services/auth_service.dart';
import 'package:kebiasaanku/state/app_settings_provider.dart';
import 'package:kebiasaanku/state/auth_provider.dart';
import 'package:kebiasaanku/state/habit_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_services.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'HomeHabitPage shows quote via FutureBuilder and records check-in',
    (WidgetTester tester) async {
      final auth = AuthProvider(
        authService: FakeAuthService(
          initialUser: const AuthUser(
            uid: 'u1',
            email: 'mahasiswa@kebiasaanku.id',
          ),
        ),
      );
      final habitProvider = HabitProvider(
        habitService: FakeHabitService(),
        quoteService: FakeQuoteService(
          quoteToReturn: const QuoteModel(
            id: 5,
            quote: 'Konsisten setiap hari membawa hasil.',
            author: 'Coach',
          ),
        ),
      );
      await habitProvider.loadInitialData(userId: 'u1');

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => AppSettingsProvider(
                prefsHelper: FakePrefsHelper(),
                firebaseService: FakeFirebaseService(),
              ),
            ),
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<HabitProvider>.value(value: habitProvider),
          ],
          child: const MaterialApp(home: HomeHabitPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('"Konsisten setiap hari membawa hasil."'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(find.text('Belajar Rutin'), 200);
      expect(find.text('Belajar Rutin'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Check-in').first, 200);
      await tester.drag(find.byType(ListView), const Offset(0, -140));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Check-in').first);
      await tester.pumpAndSettle();

      expect(find.text('Selesai'), findsOneWidget);
    },
  );

  testWidgets(
    'HomeHabitPage displays timeout error and cached quote fallback',
    (WidgetTester tester) async {
      final auth = AuthProvider(
        authService: FakeAuthService(
          initialUser: const AuthUser(
            uid: 'u1',
            email: 'mahasiswa@kebiasaanku.id',
          ),
        ),
      );
      final habitProvider = HabitProvider(
        habitService: FakeHabitService(),
        quoteService: FakeQuoteService(
          errorToThrow: TimeoutException('Request timeout'),
          cached: const QuoteModel(
            id: 2,
            quote: 'Kutipan yang tersimpan untuk mode luring.',
            author: 'Offline',
          ),
        ),
      );
      await habitProvider.loadInitialData(userId: 'u1');

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => AppSettingsProvider(
                prefsHelper: FakePrefsHelper(),
                firebaseService: FakeFirebaseService(),
              ),
            ),
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<HabitProvider>.value(value: habitProvider),
          ],
          child: const MaterialApp(home: HomeHabitPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Koneksi API kutipan habis waktu. Menampilkan kutipan tersimpan.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('"Kutipan yang tersimpan untuk mode luring."'),
        findsOneWidget,
      );
    },
  );
}
