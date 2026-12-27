import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sopaan_app/authentication/login.dart';

void main() {
  void setPhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
  }

  testWidgets('LoginScreen renders all main fields and buttons', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      const GetMaterialApp(home: LoginScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
  });

  testWidgets('Shows validation errors for empty and invalid email', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      const GetMaterialApp(home: LoginScreen()),
    );
    await tester.pumpAndSettle();

    final signInBtn = find.text('Sign in');

    await tester.ensureVisible(signInBtn);
    await tester.tap(signInBtn);
    await tester.pumpAndSettle();

    expect(find.text('Enter your email address.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'invalid-email');
    await tester.enterText(fields.at(1), 'secret123');
    await tester.ensureVisible(signInBtn);
    await tester.tap(signInBtn);
    await tester.pumpAndSettle();

    expect(
      find.text('Enter a valid email, like name@example.com.'),
      findsOneWidget,
    );
    expect(find.text('Enter your password.'), findsNothing);
  });

  testWidgets('Toggles password visibility icon', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      const GetMaterialApp(home: LoginScreen()),
    );
    await tester.pumpAndSettle();

    TextField passwordField() =>
        tester.widget<TextField>(find.byType(TextField).at(1));

    expect(passwordField().obscureText, isTrue);
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);

    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pumpAndSettle();

    expect(passwordField().obscureText, isFalse);
    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
  });
}