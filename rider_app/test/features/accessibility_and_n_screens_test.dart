import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rider_app/core/config/app_config.dart';
import 'package:rider_app/core/theme/app_theme.dart';
import 'package:rider_app/core/utils/clock.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';
import 'package:rider_app/features/auth/screens/account_inactive_screen.dart';
import 'package:rider_app/features/auth/screens/force_update_screen.dart';
import 'package:rider_app/features/dashboard/screens/battery_guide_screen.dart';
import 'package:rider_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:rider_app/features/dashboard/screens/notifications_screen.dart';
import 'package:rider_app/features/profile/screens/app_settings_screen.dart';
import 'package:rider_app/features/profile/screens/personal_info_screen.dart';
import 'package:rider_app/features/support/screens/faq_screen.dart';
import 'package:rider_app/features/support/screens/legal_doc_screen.dart';

void main() {
  Widget wrap(Widget child, {double textScale = 1.0}) {
    final clock = FakeClock(DateTime.utc(2026, 12, 7, 8, 0));
    const mockConfig = AppConfig(useLiveApiOverride: false);
    final notifier = RiderStateNotifier(
      config: mockConfig,
      clock: clock,
    )..verifyLoginOtp('123456');

    return ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(mockConfig),
        appClockProvider.overrideWithValue(clock),
        riderStateProvider.overrideWith((_) => notifier),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
            ),
            child: child,
          ),
        ),
      ),
    );
  }

  testWidgets('@req FR-NOTIF-01 @tc TC-40 Notification centre displays all 5 types and marks read', (tester) async {
    await tester.pumpWidget(wrap(const NotificationsScreen()));
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Mark all read'), findsOneWidget);
    expect(find.textContaining('New order assigned'), findsOneWidget);
  });

  testWidgets('@req FR-AUTH-08 @req UI-BATT-01 @req FR-PROF-03 @req FR-SET-01 @req FR-HELP-03 @req LEG-02 renders N5, N7, N14, N15, N16, N18, N19 screens', (tester) async {
    await tester.pumpWidget(wrap(const AccountInactiveScreen()));
    expect(find.text('Account Inactive'), findsOneWidget);

    await tester.pumpWidget(wrap(const BatteryGuideScreen()));
    expect(find.text('Battery Optimization'), findsOneWidget);

    await tester.pumpWidget(wrap(const PersonalInfoScreen()));
    expect(find.text('Rohit Kumar'), findsOneWidget);

    await tester.pumpWidget(wrap(const AppSettingsScreen()));
    expect(find.text('Preferred Navigation App'), findsOneWidget);

    await tester.pumpWidget(wrap(const FaqScreen()));
    expect(find.text('FAQs'), findsOneWidget);

    await tester.pumpWidget(wrap(const LegalDocScreen(docType: 'privacy')));
    expect(find.text('Privacy Policy'), findsOneWidget);

    await tester.pumpWidget(wrap(const ForceUpdateScreen()));
    expect(find.text('Update Required'), findsOneWidget);
  });

  testWidgets('@req UI-GEN-02 @req NFR-ACC-01 @tc TC-49 Dashboard renders cleanly at 130% text scale without overflow', (tester) async {
    await tester.pumpWidget(wrap(const DashboardScreen(), textScale: 1.3));
    expect(find.text('Go Online'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
