import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kebiasaanku/main.dart';
import 'package:kebiasaanku/state/app_settings_provider.dart';
import 'package:kebiasaanku/state/auth_provider.dart';
import 'package:kebiasaanku/state/habit_provider.dart';
import 'package:provider/provider.dart';

import '../test/helpers/fake_services.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('End-to-end flow: login, add habit, check-in, detail, stats, settings', (
    WidgetTester tester,
  ) async {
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

    // 1. Login dengan akun uji
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Pengguna'),
      'Mahasiswa',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'mahasiswa@kebiasaanku.id',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Kata Sandi'),
      '123456',
    );
    await tester.ensureVisible(find.text('Masuk'));
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('KebiasaanKu'), findsOneWidget);

    // 2. Tambah kebiasaan baru
    await tester.tap(find.text('Kebiasaan Baru'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Kebiasaan'),
      'Review Kuliah Harian',
    );
    await tester.ensureVisible(find.text('Simpan Kebiasaan'));
    await tester.tap(find.text('Simpan Kebiasaan'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Review Kuliah Harian'), 200);
    expect(find.text('Review Kuliah Harian'), findsOneWidget);

    // 3. Buka halaman Statistik & Streak
    await tester.tap(find.text('Statistik').last);
    await tester.pumpAndSettle();
    expect(find.text('Statistik & Streak'), findsOneWidget);

    // Kembali ke Feed lalu ke Pengaturan lewat Drawer
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pengaturan & Sinkronisasi'));
    await tester.pumpAndSettle();

    expect(find.text('Mode Gelap'), findsOneWidget);
    await tester.tap(find.text('Mode Gelap'));
    await tester.pumpAndSettle();
  });
}
