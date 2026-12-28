import 'package:flutter_test/flutter_test.dart';
import 'package:rider_app/core/utils/state_machine.dart';
import 'package:rider_app/data/models/order.dart';

void main() {
  group('OrderStateMachine', () {
    test('@req FR-FLOW-01 @req FR-FLOW-02 @tc TC-11 allows forward-only rider transitions', () {
      expect(
        OrderStateMachine.canRiderTransition(OrderStatus.assigned, OrderStatus.accepted),
        isTrue,
      );
      expect(
        OrderStateMachine.canRiderTransition(OrderStatus.accepted, OrderStatus.reachedRestaurant),
        isTrue,
      );
      expect(
        OrderStateMachine.canRiderTransition(OrderStatus.reachedRestaurant, OrderStatus.pickedUp),
        isTrue,
      );
      expect(
        OrderStateMachine.canRiderTransition(OrderStatus.pickedUp, OrderStatus.reachedCustomer),
        isTrue,
      );
      // Skipped / backward / terminal transitions forbidden via transition endpoint
      expect(
        OrderStateMachine.canRiderTransition(OrderStatus.assigned, OrderStatus.pickedUp),
        isFalse,
      );
      expect(
        OrderStateMachine.canRiderTransition(OrderStatus.pickedUp, OrderStatus.accepted),
        isFalse,
      );
      expect(
        OrderStateMachine.canRiderTransition(OrderStatus.reachedCustomer, OrderStatus.delivered),
        isFalse,
      );
    });

    test('@req FR-REJECT-01 @req FR-REJECT-06 @tc TC-31 reject allowed only in ASSIGNED', () {
      expect(OrderStateMachine.canReject(OrderStatus.assigned), isTrue);
      expect(OrderStateMachine.canReject(OrderStatus.accepted), isFalse);
      expect(OrderStateMachine.canReject(OrderStatus.pickedUp), isFalse);
    });

    test('@req FR-RCANCEL-01 cancel request allowed in ACCEPTED..REACHED_CUSTOMER only', () {
      expect(OrderStateMachine.canRequestCancel(OrderStatus.assigned), isFalse);
      expect(OrderStateMachine.canRequestCancel(OrderStatus.accepted), isTrue);
      expect(OrderStateMachine.canRequestCancel(OrderStatus.reachedRestaurant), isTrue);
      expect(OrderStateMachine.canRequestCancel(OrderStatus.pickedUp), isTrue);
      expect(OrderStateMachine.canRequestCancel(OrderStatus.reachedCustomer), isTrue);
      expect(OrderStateMachine.canRequestCancel(OrderStatus.delivered), isFalse);
    });

    test('@req FR-STACK-02 @req FR-STACK-06 @req FR-STACK-07 @tc TC-33 @tc TC-35 stacking and sequence rules', () {
      expect(
        OrderStateMachine.canStackAnother([OrderStatus.accepted]),
        isTrue,
      );
      expect(
        OrderStateMachine.canStackAnother([OrderStatus.pickedUp]),
        isFalse,
      );
      expect(
        OrderStateMachine.canStackAnother([OrderStatus.assigned, OrderStatus.accepted]),
        isFalse,
      );

      expect(
        OrderStateMachine.canSwapSequence([OrderStatus.pickedUp, OrderStatus.pickedUp]),
        isTrue,
      );
      expect(
        OrderStateMachine.canSwapSequence([OrderStatus.reachedCustomer, OrderStatus.pickedUp]),
        isFalse,
      );
    });
  });
}
