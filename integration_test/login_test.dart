import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sopaan_app/authentication/login.dart';
import 'package:sopaan_app/home/homepage.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const testEmail = 'test@gmail.com';
  const testPassword = 'testtest';

  testWidgets('Login validation and email/password sign-in flow', (tester) async {
    final originalOnError = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      if (details.exceptionAsString().contains('overflowed by')) {
        return;
      }
      originalOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = originalOnError);

    await Firebase.initializeApp();
    if (FirebaseAuth.instance.currentUser != null) {
      await FirebaseAuth.instance.signOut();
    }

    await tester.pumpWidget(
      const GetMaterialApp(home: LoginScreen()),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));

    final signInBtn = find.text('Sign in');

    // 1. Test empty form validation
    await tester.ensureVisible(signInBtn);
    await tester.pumpAndSettle();
    await tester.tap(signInBtn);
    await tester.pumpAndSettle();

    expect(find.text('Enter your email address.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);

    // 2. Enter valid test credentials and sign in
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));

    await tester.enterText(fields.at(0), testEmail);
    await tester.enterText(fields.at(1), testPassword);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    await tester.ensureVisible(signInBtn);
    await tester.pumpAndSettle();
    await tester.tap(signInBtn);

    // 3. Wait up to 15 seconds for Homepage or Verify Email
    for (int i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 500));
      if (find.byType(Homepage).evaluate().isNotEmpty ||
          find.text('Verify Email').evaluate().isNotEmpty) {
        break;
      }
    }

    expect(
      find.byType(Homepage).evaluate().isNotEmpty ||
          find.text('Verify Email').evaluate().isNotEmpty,
      isTrue,
    );
  });
}