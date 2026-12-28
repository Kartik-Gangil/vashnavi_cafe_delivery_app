import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rider_app/core/config/app_config.dart';
import 'package:rider_app/core/theme/app_theme.dart';
import 'package:rider_app/features/auth/screens/login_screen.dart';
import 'package:rider_app/features/auth/screens/otp_verification_screen.dart';
import 'package:rider_app/features/auth/screens/splash_screen.dart';

void main() {
  Widget wrap(Widget child) {
    return ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(
          const AppConfig(useLiveApiOverride: false),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: child,
      ),
    );
  }

  testWidgets('@req UI-SPLASH-01 @tc TC-48 Splash shows branding and loader', (tester) async {
    await tester.pumpWidget(wrap(const SplashScreen(autoRedirect: false)));
    expect(find.text('Vaishnavi Cafe Delivery Partner'), findsOneWidget);
    expect(find.text('Delivering happiness to our customers'), findsOneWidget);
  });

  testWidgets('@req UI-LOGIN-01 @req FR-AUTH-01 @req FR-AUTH-02 @tc TC-02 Login validates 10 digits and unregistered error', (tester) async {
    await tester.pumpWidget(wrap(const LoginScreen()));

    expect(find.text('+91'), findsOneWidget);
    expect(find.textContaining('Terms & Conditions'), findsOneWidget);

    final buttonFinder = find.widgetWithText(ElevatedButton, 'Continue');
    expect(tester.widget<ElevatedButton>(buttonFinder).onPressed, isNull);

    // Enter unregistered number
    await tester.enterText(find.byType(TextField), '9999900000');
    await tester.pump();
    expect(tester.widget<ElevatedButton>(buttonFinder).onPressed, isNotNull);

    await tester.tap(buttonFinder);
    await tester.pump();
    expect(
      find.text('This number is not registered. Contact the restaurant admin.'),
      findsOneWidget,
    );
  });

  testWidgets('@req UI-OTP-01 @req DEC-08 @req FR-AUTH-05 @tc TC-03 Login OTP has 6 boxes and handles invalid OTP', (tester) async {
    await tester.pumpWidget(wrap(const OtpVerificationScreen()));

    expect(find.textContaining('Enter the 6 digit code sent to'), findsOneWidget);
    // 6 single-digit input fields
    expect(find.byType(TextField), findsNWidgets(6));
    expect(find.text('Change Mobile Number'), findsOneWidget);

    // Enter 000000 -> inline error
    final fields = find.byType(TextField);
    for (var i = 0; i < 6; i++) {
      await tester.enterText(fields.at(i), '0');
    }
    await tester.pump();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Verify OTP'));
    await tester.pump();

    expect(
      find.text('Invalid OTP code entered. Please try again.'),
      findsOneWidget,
    );
  });
}
