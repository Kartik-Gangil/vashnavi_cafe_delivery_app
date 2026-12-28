import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rider_app/core/config/app_config.dart';
import 'package:rider_app/core/theme/app_theme.dart';
import 'package:rider_app/core/utils/clock.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';
import 'package:rider_app/data/models/rider.dart';
import 'package:rider_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:rider_app/features/dashboard/screens/location_disclosure_screen.dart';
import 'package:rider_app/features/orders/screens/assigned_orders_screen.dart';

void main() {
  RiderStateNotifier makeNotifier({bool online = false, bool granted = false}) {
    final notifier = RiderStateNotifier(
      config: const AppConfig(),
      clock: FakeClock(DateTime.utc(2026, 12, 7, 8, 0)),
    );
    notifier.verifyLoginOtp('123456');
    if (granted) {
      notifier.setLocationPermission(LocationPermissionLevel.alwaysGranted);
    }
    if (online && granted) {
      notifier.tryGoOnline();
    }
    return notifier;
  }

  Widget wrapWithNotifier(RiderStateNotifier notifier, Widget child) {
    return ProviderScope(
      overrides: [
        riderStateProvider.overrideWith((_) => notifier),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: child,
      ),
    );
  }

  testWidgets('@req UI-DASH-01 @req FR-DASH-01 @tc TC-45 Dashboard offline state shows pill and Go Online button', (tester) async {
    final notifier = makeNotifier(online: false, granted: false);
    await tester.pumpWidget(wrapWithNotifier(notifier, const DashboardScreen()));

    expect(find.text('Offline'), findsOneWidget);
    expect(find.text('You are offline'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Go Online'), findsOneWidget);
  });

  testWidgets('@req FR-DASH-02 @req FR-DASH-03 @req FR-DASH-08 @tc TC-45 Dashboard online shows greeting, active card with +1 more, and summary', (tester) async {
    final notifier = makeNotifier(online: true, granted: true);
    await tester.pumpWidget(wrapWithNotifier(notifier, const DashboardScreen()));

    expect(find.text('Online'), findsOneWidget);
    expect(find.text('Hello, Rohit'), findsOneWidget);
    expect(find.text('Active Delivery'), findsOneWidget);
    expect(find.text('#1035'), findsOneWidget);
    expect(find.text('+1 more'), findsOneWidget);
    expect(find.text("Today's Summary"), findsOneWidget);

    // Tapping Online pill while holding active orders blocks going offline
    await tester.tap(find.text('Online'));
    await tester.pumpAndSettle();
    expect(find.text('Complete your active delivery first.'), findsOneWidget);
  });

  testWidgets('@req UI-PERM-01 @req LEG-01 @tc TC-25 Location disclosure explains background location before grant', (tester) async {
    final notifier = makeNotifier();
    await tester.pumpWidget(wrapWithNotifier(notifier, const LocationDisclosureScreen()));

    expect(find.textContaining('background'), findsWidgets);
    expect(find.widgetWithText(ElevatedButton, 'Allow Always Location'), findsOneWidget);
  });

  testWidgets('@req UI-ORD-02 @tc TC-53 Assigned Orders list shows 2 cards with New badge and filter', (tester) async {
    final notifier = makeNotifier(online: true, granted: true);
    await tester.pumpWidget(wrapWithNotifier(notifier, const AssignedOrdersScreen()));

    expect(find.text('Assigned Orders (2)'), findsOneWidget);
    expect(find.text('#1035'), findsOneWidget);
    expect(find.text('#1036'), findsOneWidget);
    expect(find.text('New'), findsNWidgets(2));
    expect(find.byIcon(Icons.filter_list_rounded), findsOneWidget);
  });
}
