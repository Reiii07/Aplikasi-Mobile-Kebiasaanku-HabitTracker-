import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kebiasaanku/pages/login_page.dart';
import 'package:kebiasaanku/pages/register_page.dart';
import 'package:kebiasaanku/state/auth_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_services.dart';

void main() {
  testWidgets('LoginPage validates inputs and toggles password visibility', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final authProvider = AuthProvider(authService: FakeAuthService());

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProvider,
        child: MaterialApp(
          home: const LoginPage(),
          routes: {
            '/register': (_) => const Scaffold(body: Text('Register Screen')),
            '/home': (_) => const Scaffold(body: Text('Home Screen')),
          },
        ),
      ),
    );

    // Submit kosong memicu validator
    await tester.ensureVisible(find.text('Masuk'));
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Nama pengguna wajib diisi'), findsOneWidget);
    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Kata sandi minimal 6 karakter'), findsOneWidget);

    // Toggle visibility kata sandi
    await tester.tap(find.byTooltip('Tampilkan kata sandi'));
    await tester.pump();
    expect(find.byTooltip('Sembunyikan kata sandi'), findsOneWidget);

    // Isi akun valid lalu masuk
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Pengguna'),
      'Andi',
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

    expect(find.text('Home Screen'), findsOneWidget);
  });

  testWidgets('RegisterPage requires Nama Pengguna and creates account', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final authProvider = AuthProvider(authService: FakeAuthService());

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProvider,
        child: MaterialApp(
          home: const RegisterPage(),
          routes: {
            '/home': (_) => const Scaffold(body: Text('Home Screen')),
          },
        ),
      ),
    );

    await tester.ensureVisible(find.text('Daftar'));
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Nama pengguna wajib diisi'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Pengguna'),
      'Budi',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'budi@kebiasaanku.id',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Kata Sandi'),
      '123456',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Konfirmasi Kata Sandi'),
      '123456',
    );
    await tester.ensureVisible(find.text('Daftar'));
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();

    expect(find.text('Home Screen'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('display_name'), 'Budi');
  });
}
