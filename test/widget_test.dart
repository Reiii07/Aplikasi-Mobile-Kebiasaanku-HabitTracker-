import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kebiasaanku/main.dart';
import 'package:kebiasaanku/state/app_settings_provider.dart';
import 'package:kebiasaanku/state/auth_provider.dart';
import 'package:kebiasaanku/state/habit_provider.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('KebiasaanKuApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AppSettingsProvider()),
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => HabitProvider()),
        ],
        child: const KebiasaanKuApp(),
      ),
    );
    await tester.pump();

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}