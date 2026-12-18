import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kebiasaanku/main.dart';
import 'package:kebiasaanku/state/app_settings_provider.dart';
import 'package:kebiasaanku/state/auth_provider.dart';
import 'package:kebiasaanku/state/habit_provider.dart';
import 'package:provider/provider.dart';

import 'helpers/fake_services.dart';

void main() {
  testWidgets('KebiasaanKuApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => AppSettingsProvider(
              prefsHelper: FakePrefsHelper(),
              firebaseService: FakeFirebaseService(),
            ),
          ),
          ChangeNotifierProvider(
            create: (_) => AuthProvider(authService: FakeAuthService()),
          ),
          ChangeNotifierProvider(
            create: (_) => HabitProvider(
              habitService: FakeHabitService(),
              quoteService: FakeQuoteService(),
            ),
          ),
        ],
        child: const KebiasaanKuApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Masuk — KebiasaanKu'), findsOneWidget);
  });
}
