import 'package:rider_app/data/models/order.dart';

// @req FR-FLOW-01 @req FR-FLOW-02 @req FR-REJECT-01 @req FR-RCANCEL-01 @req FR-STACK-02 @req FR-STACK-06
class OrderStateMachine {
  const OrderStateMachine._();

  static const Map<OrderStatus, OrderStatus> _nextRiderStatus = {
    OrderStatus.assigned: OrderStatus.accepted,
    OrderStatus.accepted: OrderStatus.reachedRestaurant,
    OrderStatus.reachedRestaurant: OrderStatus.pickedUp,
    OrderStatus.pickedUp: OrderStatus.reachedCustomer,
  };

  static bool canRiderTransition(OrderStatus from, OrderStatus to) {
    return _nextRiderStatus[from] == to;
  }

  static OrderStatus? nextRiderStatus(OrderStatus from) => _nextRiderStatus[from];

  static bool canReject(OrderStatus status) => status == OrderStatus.assigned;

  static bool canRequestCancel(OrderStatus status) {
    return status == OrderStatus.accepted ||
        status == OrderStatus.reachedRestaurant ||
        status == OrderStatus.pickedUp ||
        status == OrderStatus.reachedCustomer;
  }

  static bool canCallCustomer(OrderStatus status) {
    return status == OrderStatus.accepted ||
        status == OrderStatus.reachedRestaurant ||
        status == OrderStatus.pickedUp ||
        status == OrderStatus.reachedCustomer;
  }

  static bool canStackAnother(List<OrderStatus> heldStatuses) {
    if (heldStatuses.isEmpty) return true;
    if (heldStatuses.length >= 2) return false;
    return heldStatuses.every(
      (s) =>
          s == OrderStatus.assigned ||
          s == OrderStatus.accepted ||
          s == OrderStatus.reachedRestaurant,
    );
  }

  static bool canSwapSequence(List<OrderStatus> heldStatuses) {
    final pickedOrLater = heldStatuses
        .where(
          (s) => s == OrderStatus.pickedUp || s == OrderStatus.reachedCustomer,
        )
        .toList();
    if (pickedOrLater.length != 2) return false;
    return !pickedOrLater.any((s) => s == OrderStatus.reachedCustomer);
  }
}
