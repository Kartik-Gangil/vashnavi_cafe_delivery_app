import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rider_app/core/config/app_config.dart';
import 'package:rider_app/core/theme/app_theme.dart';
import 'package:rider_app/core/utils/clock.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';
import 'package:rider_app/data/models/rider.dart';
import 'package:rider_app/features/orders/screens/navigate_customer_screen.dart';
import 'package:rider_app/features/orders/screens/order_accepted_screen.dart';
import 'package:rider_app/features/orders/screens/order_details_screen.dart';
import 'package:rider_app/features/orders/screens/pickup_confirmation_screen.dart';
import 'package:rider_app/features/orders/screens/reached_restaurant_screen.dart';
import 'package:rider_app/features/otp/screens/delivery_otp_screen.dart';
import 'package:rider_app/features/otp/screens/delivery_success_screen.dart';

void main() {
  RiderStateNotifier makeNotifier() {
    final notifier = RiderStateNotifier(
      config: const AppConfig(),
      clock: FakeClock(DateTime.utc(2026, 12, 7, 8, 0)),
    );
    notifier.verifyLoginOtp('123456');
    notifier.setLocationPermission(LocationPermissionLevel.alwaysGranted);
    notifier.tryGoOnline();
    return notifier;
  }

  Widget wrap(RiderStateNotifier notifier, Widget child) {
    return ProviderScope(
      overrides: [riderStateProvider.overrideWith((_) => notifier)],
      child: MaterialApp(theme: AppTheme.light(), home: child),
    );
  }

  testWidgets('@req UI-ORD-01 @req FR-CALL-01 @req FR-REJECT-01 OrderDetails hides call before accept and shows Accept/Reject', (tester) async {
    final notifier = makeNotifier();
    await tester.pumpWidget(wrap(notifier, const OrderDetailsScreen(orderId: 'ord-1035')));

    expect(find.text('#1035'), findsOneWidget);
    expect(find.text('Accept Order'), findsOneWidget);
    expect(find.text('Reject Order'), findsOneWidget);
    expect(find.text('Call Customer'), findsNothing);

    // Reject dialog shows reason chips (N8)
    await tester.tap(find.text('Reject Order'));
    await tester.pumpAndSettle();
    expect(find.text('Are you sure you want to reject this order?'), findsOneWidget);
    expect(find.text('Too far'), findsOneWidget);
    expect(find.text('Yes, Reject'), findsOneWidget);
  });

  testWidgets('@req UI-ORD-03 @tc TC-53 OrderAccepted merged screen shows actions', (tester) async {
    final notifier = makeNotifier();
    notifier.acceptOrder('ord-1035');
    await tester.pumpWidget(wrap(notifier, const OrderAcceptedScreen(orderId: 'ord-1035')));

    expect(find.text('Order Accepted!'), findsOneWidget);
    expect(find.text('Start Navigation'), findsOneWidget);
    expect(find.text('View Order Details'), findsOneWidget);
    expect(find.text('Go to Dashboard'), findsOneWidget);
  });

  testWidgets('@req FR-FLOW-07 @req FR-STACK-03 @req FR-STACK-04 @tc TC-34 ReachedRestaurant and PickupConfirmation handle stacked orders', (tester) async {
    final notifier = makeNotifier();
    notifier.acceptOrder('ord-1035');
    notifier.acceptOrder('ord-1036');

    await tester.pumpWidget(wrap(notifier, const ReachedRestaurantScreen()));
    expect(find.text('Confirm Arrival'), findsOneWidget);
    expect(find.text('#1035'), findsOneWidget);
    expect(find.text('#1036'), findsOneWidget);

    notifier.markAllReachedRestaurant();
    await tester.pumpWidget(wrap(notifier, const PickupConfirmationScreen()));
    expect(find.text('#1035'), findsOneWidget);
    expect(find.textContaining('Confirm Pickup'), findsWidgets);
  });

  testWidgets('@req UI-MAP-01 @req FR-STACK-06 @tc TC-35 NavigateCustomer shows Stop 1 of 2 and Swap', (tester) async {
    final notifier = makeNotifier();
    notifier.acceptOrder('ord-1035');
    notifier.acceptOrder('ord-1036');
    notifier.markAllReachedRestaurant();
    notifier.confirmPickup('ord-1035');
    notifier.confirmPickup('ord-1036');

    await tester.pumpWidget(wrap(notifier, const NavigateCustomerScreen()));
    expect(find.text('Stop 1 of 2'), findsOneWidget);
    expect(find.text('Swap Stop'), findsOneWidget);
    expect(find.text('Open in Maps'), findsOneWidget);
    expect(find.text('I Have Reached'), findsOneWidget);
  });

  testWidgets('@req UI-OTP-02 @req FR-PAY-02 @req UI-DONE-01 @req DEC-20 @tc TC-12 DeliveryOtp COD gate and DeliverySuccess wording', (tester) async {
    final notifier = makeNotifier();
    notifier.acceptOrder('ord-1036'); // COD order
    notifier.markOrderReachedRestaurant('ord-1036');
    notifier.confirmPickup('ord-1036');
    notifier.markReachedCustomer('ord-1036');

    await tester.pumpWidget(wrap(notifier, const DeliveryOtpScreen(orderId: 'ord-1036')));
    expect(find.textContaining('Collect ₹230 in cash'), findsOneWidget);
    expect(find.text('Cancel Delivery'), findsOneWidget);
    final verifyBtn = find.widgetWithText(ElevatedButton, 'Verify OTP');
    expect(tester.widget<ElevatedButton>(verifyBtn).onPressed, isNull);

    // Confirm cash collected
    await tester.tap(find.text('Cash collected'));
    await tester.pump();

    // Success screen uses Earned (DEC-20) and Next delivery / Back to Dashboard
    notifier.verifyDeliveryOtp('ord-1036', '8421');
    await tester.pumpWidget(wrap(notifier, const DeliverySuccessScreen(orderId: 'ord-1036')));
    expect(find.text('Order Delivered!'), findsOneWidget);
    expect(find.text('Earned'), findsOneWidget);
    expect(find.text('Paid to you'), findsNothing);
    expect(find.text('Back to Dashboard'), findsOneWidget);
  });
}
