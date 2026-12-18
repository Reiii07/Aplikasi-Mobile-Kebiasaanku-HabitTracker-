import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kebiasaanku/pages/habit_form_page.dart';
import 'package:kebiasaanku/services/auth_service.dart';
import 'package:kebiasaanku/state/app_settings_provider.dart';
import 'package:kebiasaanku/state/auth_provider.dart';
import 'package:kebiasaanku/state/habit_provider.dart';
import 'package:provider/provider.dart';

import '../helpers/fake_services.dart';

void main() {
  testWidgets('HabitFormPage creates a new habit and supports edit mode', (
    WidgetTester tester,
  ) async {
    final habitProvider = HabitProvider(
      habitService: FakeHabitService(),
      quoteService: FakeQuoteService(),
    );
    await habitProvider.loadInitialData(userId: 'u1', seedIfEmpty: false);

    Widget wrapWithRoute({required Widget Function() pageBuilder}) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => AppSettingsProvider(
              prefsHelper: FakePrefsHelper(),
              firebaseService: FakeFirebaseService(),
            ),
          ),
          ChangeNotifierProvider(
            create: (_) => AuthProvider(
              authService: FakeAuthService(
                initialUser: const AuthUser(uid: 'u1', email: 'u1@mail.com'),
              ),
            ),
          ),
          ChangeNotifierProvider<HabitProvider>.value(value: habitProvider),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => pageBuilder()),
                ),
                child: const Text('Buka Form'),
              ),
            ),
          ),
        ),
      );
    }

    await tester.pumpWidget(
      wrapWithRoute(pageBuilder: () => const HabitFormPage()),
    );
    await tester.tap(find.text('Buka Form'));
    await tester.pumpAndSettle();

    // Validasi kosong
    await tester.ensureVisible(find.text('Simpan Kebiasaan'));
    await tester.tap(find.text('Simpan Kebiasaan'));
    await tester.pumpAndSettle();
    expect(find.text('Nama kebiasaan wajib diisi'), findsOneWidget);

    // Isi form dan simpan
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Kebiasaan'),
      'Membaca Jurnal',
    );
    await tester.ensureVisible(find.text('Simpan Kebiasaan'));
    await tester.tap(find.text('Simpan Kebiasaan'));
    await tester.pumpAndSettle();

    expect(
      habitProvider.habits.any((h) => h.title == 'Membaca Jurnal'),
      isTrue,
    );

    // Uji mode Edit dengan passing object HabitModel
    final created = habitProvider.habits.firstWhere(
      (h) => h.title == 'Membaca Jurnal',
    );
    await tester.pumpWidget(
      wrapWithRoute(pageBuilder: () => HabitFormPage(initialHabit: created)),
    );
    await tester.tap(find.text('Buka Form'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Kebiasaan'), findsOneWidget);
    expect(find.text('Perbarui Kebiasaan'), findsOneWidget);
  });
}
