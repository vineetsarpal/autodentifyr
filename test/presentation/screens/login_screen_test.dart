import 'package:autodentifyr/core/theme/theme.dart';
import 'package:autodentifyr/presentation/bloc/auth/auth_bloc.dart';
import 'package:autodentifyr/presentation/screens/login_screen.dart';
import 'package:autodentifyr/services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<_FakeAuthService> pumpLogin(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    final service = _FakeAuthService();
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: BlocProvider(
          create: (_) => AuthBloc(service),
          child: const LoginScreen(),
        ),
      ),
    );
    return service;
  }

  testWidgets('signs in, then switches to creating an account', (tester) async {
    final service = await pumpLogin(tester);
    await tester.enterText(find.byType(TextField).first, ' a@example.com ');
    await tester.enterText(find.byType(TextField).last, 'secret');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(service.calls, ['signIn a@example.com']);
    // The button comes back after a failed attempt, with the reason shown.
    expect(
      find.text('An unexpected error occurred. Please try again.'),
      findsOneWidget,
    );

    await tester.tap(find.text('New here? Create an account'));
    await tester.pumpAndSettle();
    expect(find.text('Forgot password?'), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();
    expect(service.calls.last, 'signUp a@example.com');
  });

  testWidgets('centers the logo, name and tagline', (tester) async {
    await pumpLogin(tester);
    expect(tester.getCenter(find.byType(ClipRRect).first).dx, 195);
    expect(
      tester.getCenter(find.text('AutoDentifyr')).dx,
      moreOrLessEquals(195, epsilon: .5),
    );
    expect(
      tester.widget<Text>(find.text('Damage decoded')).textAlign,
      TextAlign.center,
    );
  });

  testWidgets('asks for an email before resetting a password', (tester) async {
    final service = await pumpLogin(tester);
    await tester.tap(find.text('Forgot password?'));
    await tester.pump();
    expect(find.text('Please enter your email first.'), findsOneWidget);
    expect(service.calls, isEmpty);
  });

  for (final (size, scale) in [
    (const Size(320, 568), 2.0),
    (const Size(844, 390), 1.0),
  ]) {
    testWidgets('fits $size at ${scale}x text in both modes', (tester) async {
      await pumpLogin(tester, size: size, textScale: scale);
      expect(tester.takeException(), isNull);
      final toggle = find.text('New here? Create an account');
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Continue with Google'));
      expect(find.text('Continue with Google').hitTestable(), findsOneWidget);
    });
  }
}

class _FakeAuthService extends Fake implements AuthService {
  final calls = <String>[];

  @override
  Stream<User?> get user => const Stream.empty();

  @override
  Future<UserCredential> signInWithEmail(String email, String password) async {
    calls.add('signIn $email');
    throw StateError('offline');
  }

  @override
  Future<UserCredential> signUpWithEmail(String email, String password) async {
    calls.add('signUp $email');
    throw StateError('offline');
  }
}
