import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kebiasaanku/pages/login_page.dart';
import 'package:kebiasaanku/state/auth_provider.dart';
import 'package:provider/provider.dart';

import '../helpers/fake_services.dart';

void main() {
  testWidgets('LoginPage validates inputs and toggles password visibility', (
    WidgetTester tester,
  ) async {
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

    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Kata sandi minimal 6 karakter'), findsOneWidget);

    // Toggle visibility kata sandi
    await tester.tap(find.byTooltip('Tampilkan kata sandi'));
    await tester.pump();
    expect(find.byTooltip('Sembunyikan kata sandi'), findsOneWidget);

    // Isi akun valid lalu masuk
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
}
