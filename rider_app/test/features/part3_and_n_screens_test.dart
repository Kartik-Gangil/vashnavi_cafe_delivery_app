import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rider_app/core/config/app_config.dart';
import 'package:rider_app/core/theme/app_theme.dart';
import 'package:rider_app/core/utils/clock.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';
import 'package:rider_app/features/history/screens/history_detail_screen.dart';
import 'package:rider_app/features/history/screens/order_history_screen.dart';
import 'package:rider_app/features/profile/screens/earnings_summary_screen.dart';
import 'package:rider_app/features/profile/screens/profile_screen.dart';
import 'package:rider_app/features/support/screens/help_support_screen.dart';
import 'package:rider_app/features/support/screens/support_chat_screen.dart';

void main() {
  Widget wrap({
    required Widget child,
    AppConfig config = const AppConfig(useLiveApiOverride: false),
  }) {
    final clock = FakeClock(DateTime.utc(2026, 12, 7, 8, 0));
    final notifier = RiderStateNotifier(config: config, clock: clock)
      ..verifyLoginOtp('123456');
    return ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(config),
        appClockProvider.overrideWithValue(clock),
        riderStateProvider.overrideWith((_) => notifier),
      ],
      child: MaterialApp(theme: AppTheme.light(), home: child),
    );
  }

  testWidgets('@req UI-HIST-01 @req FR-HIST-02 @tc TC-23 History tabs default Delivered and Cancelled includes Failed', (tester) async {
    await tester.pumpWidget(wrap(child: const OrderHistoryScreen()));

    expect(find.text('Order History'), findsOneWidget);
    expect(find.text('Delivered'), findsWidgets);
    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.text('#1034'), findsOneWidget);
    expect(find.byIcon(Icons.calendar_today_outlined), findsOneWidget);

    // Switch to Cancelled tab + This Month chip so #1032 (yesterday, Sunday) and #1030 (3d ago) show
    await tester.tap(find.text('Cancelled'));
    await tester.pump();
    await tester.tap(find.text('This Month'));
    await tester.pump();

    expect(find.text('#1032'), findsOneWidget);
    expect(find.text('#1030'), findsOneWidget);
    expect(find.text('Failed'), findsOneWidget);
  });

  testWidgets('@req FR-HIST-03 @req FR-EARN-06 @tc TC-23 HistoryDetail shows first name only, no phone, and earnings breakdown', (tester) async {
    await tester.pumpWidget(wrap(child: const HistoryDetailScreen(orderId: 'ord-1034')));

    expect(find.text('#1034'), findsOneWidget);
    expect(find.text('Ankit'), findsOneWidget);
    expect(find.text('Ankit Verma'), findsNothing);
    expect(find.byIcon(Icons.phone_outlined), findsNothing);
    expect(find.text('Base Fare'), findsOneWidget);
    expect(find.text('Distance Pay'), findsOneWidget);
    expect(find.text('Total Earned'), findsOneWidget);
  });

  testWidgets('@req UI-PROF-01 @req FR-PROF-01 @req FR-PROF-03 @req DEC-11 @tc TC-05 @tc TC-47 Profile hides Bank Details/Documents and guards Logout', (tester) async {
    final clock = FakeClock(DateTime.utc(2026, 12, 7, 8, 0));
    final notifier = RiderStateNotifier(config: const AppConfig(), clock: clock)
      ..verifyLoginOtp('123456');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appClockProvider.overrideWithValue(clock),
          riderStateProvider.overrideWith((_) => notifier),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: const ProfileScreen()),
      ),
    );

    expect(find.text('Rohit Kumar'), findsOneWidget);
    expect(find.text('Verified Partner'), findsOneWidget);
    expect(find.text('Hero Electric Optima CX'), findsOneWidget);
    expect(find.text('EV'), findsOneWidget);
    expect(find.text('Personal Information'), findsOneWidget);
    expect(find.text('Earnings Summary'), findsOneWidget);
    expect(find.text('Help & Support'), findsOneWidget);
    expect(find.text('App Settings'), findsOneWidget);
    expect(find.text('Bank Details'), findsNothing);
    expect(find.text('Documents'), findsNothing);

    await tester.scrollUntilVisible(find.text('Log Out'), 200);
    await tester.tap(find.text('Log Out'));
    await tester.pumpAndSettle();
    expect(find.text('Complete your active delivery before logging out'), findsOneWidget);

    // Clear active orders, dismiss snackbar, then verify Logout confirmation sheet opens
    notifier.rejectOrder('ord-1035');
    notifier.rejectOrder('ord-1036');
    ScaffoldMessenger.of(tester.element(find.byType(ProfileScreen)))
        .hideCurrentSnackBar();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log Out'));
    await tester.pumpAndSettle();
    expect(find.text('Are you sure you want to log out from the app?'), findsOneWidget);
    expect(find.text('Yes, Log Out'), findsOneWidget);
  });

  testWidgets('@req FR-HELP-01 @req FR-HELP-02 @req DEC-13 @tc TC-46 Help & Support renders hours and 24x7 only when configured', (tester) async {
    await tester.pumpWidget(wrap(child: const HelpSupportScreen()));
    expect(find.textContaining('09:00 AM - 11:00 PM IST'), findsOneWidget);
    expect(find.text('24x7 Customer Support'), findsNothing);
    expect(find.text('FAQs'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('SOS Emergency'), 200);
    expect(find.text('SOS Emergency'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      wrap(
        child: const HelpSupportScreen(),
        config: const AppConfig(is24x7Support: true),
      ),
    );
    expect(find.text('24x7 Customer Support'), findsOneWidget);
  });

  testWidgets('@req UI-CHAT-01 @req FR-SUP-02 @tc TC-24 SupportChat shows outside-hours notice N6', (tester) async {
    await tester.pumpWidget(
      wrap(
        child: const SupportChatScreen(),
        config: const AppConfig(isSupportOpenNow: false),
      ),
    );
    expect(find.textContaining('Support hours: 09:00 AM - 11:00 PM IST'), findsOneWidget);
  });

  testWidgets('@req FR-EARN-07 @tc TC-44 EarningsSummary displays Earned totals and ranges', (tester) async {
    await tester.pumpWidget(wrap(child: const EarningsSummaryScreen()));
    expect(find.text('Earnings Summary'), findsOneWidget);
    expect(find.textContaining('Earned'), findsWidgets);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('This Week'), findsOneWidget);
    expect(find.text('This Month'), findsOneWidget);
  });
}
