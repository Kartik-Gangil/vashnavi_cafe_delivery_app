import 'package:flutter_test/flutter_test.dart';
import 'package:rider_app/core/config/app_config.dart';
import 'package:rider_app/core/utils/clock.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';
import 'package:rider_app/data/models/order.dart';
import 'package:rider_app/data/models/rider.dart';

void main() {
  late FakeClock clock;
  late RiderStateNotifier notifier;

  setUp(() {
    clock = FakeClock(DateTime.utc(2026, 12, 7, 8, 0));
    notifier = RiderStateNotifier(
      config: const AppConfig(),
      clock: clock,
    );
  });

  group('Auth & Work Status', () {
    test('@req FR-AUTH-02 @req FR-AUTH-08 @tc TC-02 checks unregistered and inactive numbers', () {
      expect(notifier.checkMobileNumber('9999900000'), MobileCheckResult.notRegistered);
      expect(notifier.checkMobileNumber('9999900009'), MobileCheckResult.inactive);
      expect(notifier.checkMobileNumber('9876543210'), MobileCheckResult.ok);
    });

    test('@req FR-AUTH-03 @req FR-AUTH-05 @tc TC-01 @tc TC-03 handles 6-digit login OTP', () {
      expect(notifier.verifyLoginOtp('000000'), isFalse);
      expect(notifier.state.isAuthenticated, isFalse);

      expect(notifier.verifyLoginOtp('123456'), isTrue);
      expect(notifier.state.isAuthenticated, isTrue);
    });

    test('@req FR-DASH-01 @req FR-DASH-02 @tc TC-05 @tc TC-25 gates Online on permission and Offline on active orders', () async {
      notifier.verifyLoginOtp('123456');
      await notifier.setLocationPermission(LocationPermissionLevel.denied);
      expect(notifier.tryGoOnline(), isFalse);
      expect(notifier.state.workStatus, WorkStatus.offline);

      await notifier.setLocationPermission(LocationPermissionLevel.alwaysGranted);
      expect(notifier.tryGoOnline(), isTrue);
      expect(notifier.state.workStatus, WorkStatus.online);

      // With active orders, going offline and logout are blocked
      expect(notifier.state.heldOrders, isNotEmpty);
      expect(notifier.tryGoOffline(), isFalse);
      expect(notifier.tryLogout(), isFalse);
    });
  });

  group('Order Lifecycle, Reject, Stacking & OTP', () {
    setUp(() async {
      notifier.verifyLoginOtp('123456');
      await notifier.setLocationPermission(LocationPermissionLevel.alwaysGranted);
      notifier.tryGoOnline();
    });

    test('@req FR-REJECT-01 @req FR-REJECT-06 @tc TC-31 rejects ASSIGNED order only and keeps other stacked order', () {
      final assigned = notifier.state.assignedOrders;
      expect(assigned, isNotEmpty);
      final target = assigned.first;
      final beforeCount = notifier.state.heldOrders.length;

      expect(notifier.rejectOrder(target.id, reason: RejectReasonCode.tooFar), isTrue);
      expect(notifier.state.heldOrders.length, beforeCount - 1);
      expect(
        notifier.state.historyOrders.any((o) => o.id == target.id),
        isFalse,
      );
    });

    test('@req FR-STACK-03 @req FR-STACK-04 @req FR-STACK-06 @req FR-STACK-07 @tc TC-34 @tc TC-35 walks stacked batch flow', () {
      // Accept both assigned orders
      for (final o in List<Order>.from(notifier.state.assignedOrders)) {
        expect(notifier.acceptOrder(o.id), isTrue);
      }
      expect(notifier.state.acceptedOrders.length, 2);

      // Reached restaurant transitions all accepted orders together
      expect(notifier.markAllReachedRestaurant(), isTrue);
      expect(
        notifier.state.heldOrders.every((o) => o.status == OrderStatus.reachedRestaurant),
        isTrue,
      );

      // Pickup each order independently
      final ids = notifier.state.heldOrders.map((o) => o.id).toList();
      expect(notifier.confirmPickup(ids[0]), isTrue);
      expect(notifier.confirmPickup(ids[1]), isTrue);

      final stop1Before = notifier.state.currentStop!;
      expect(notifier.swapDeliverySequence(), isTrue);
      final stop1After = notifier.state.currentStop!;
      expect(stop1After.id, isNot(stop1Before.id));

      // Non-current stop cannot be marked reached customer
      final nonCurrent = notifier.state.heldOrders.firstWhere((o) => o.id != stop1After.id);
      expect(notifier.markReachedCustomer(nonCurrent.id), isFalse);

      // Current stop moves to REACHED_CUSTOMER, locking sequence swap
      expect(notifier.markReachedCustomer(stop1After.id), isTrue);
      expect(notifier.swapDeliverySequence(), isFalse);
    });

    test('@req FR-PAY-02 @req FR-OTP-05 @req FR-OTP-06 @req FR-OFF-06 @tc TC-12 @tc TC-13 @tc TC-14 @tc TC-22 gates COD and OTP lock and offline rules', () {
      // Move a COD order (#1036) to REACHED_CUSTOMER
      final codOrder = notifier.state.heldOrders.firstWhere((o) => o.paymentType == PaymentType.cod);
      notifier.acceptOrder(codOrder.id);
      notifier.markOrderReachedRestaurant(codOrder.id);
      notifier.confirmPickup(codOrder.id);
      // Ensure it is current stop
      if (notifier.state.currentStop?.id != codOrder.id) {
        notifier.swapDeliverySequence();
      }
      notifier.markReachedCustomer(codOrder.id);

      // Cannot verify OTP before cash collected on COD
      final preCash = notifier.verifyDeliveryOtp(codOrder.id, '8421');
      expect(preCash.errorCode, 'CASH_NOT_CONFIRMED');

      expect(notifier.confirmCashCollected(codOrder.id), isTrue);

      // Offline blocks OTP verify
      notifier.setConnectivity(false);
      final offlineRes = notifier.verifyDeliveryOtp(codOrder.id, '8421');
      expect(offlineRes.errorCode, 'OFFLINE');
      notifier.setConnectivity(true);

      // 5 wrong attempts lock OTP
      for (var i = 0; i < 4; i++) {
        final wrong = notifier.verifyDeliveryOtp(codOrder.id, '1111');
        expect(wrong.success, isFalse);
        expect(wrong.attemptsLeft, 4 - i);
      }
      final fifth = notifier.verifyDeliveryOtp(codOrder.id, '1111');
      expect(fifth.locked, isTrue);
    });
  });
}
