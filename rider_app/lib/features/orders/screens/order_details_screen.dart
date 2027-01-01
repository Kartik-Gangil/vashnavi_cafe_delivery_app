import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rider_app/core/router/route_paths.dart';
import 'package:rider_app/core/services/maps_launcher.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/core/utils/formatters.dart';
import 'package:rider_app/core/utils/state_machine.dart';
import 'package:rider_app/core/widgets/bottom_action_bar.dart';
import 'package:rider_app/core/widgets/safety_footer.dart';
import 'package:rider_app/core/widgets/skeleton_loader.dart';
import 'package:rider_app/core/widgets/state_views.dart';
import 'package:rider_app/core/widgets/status_chip.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';
import 'package:rider_app/data/models/delivery_api_models.dart';
import 'package:rider_app/data/models/order.dart';
import 'package:rider_app/features/orders/widgets/quick_actions_row.dart';

// @req UI-ORD-01 @req FR-ASSIGN-09 @req FR-CALL-01 @req FR-REJECT-01 Part 1 · 3.3 & Part 2 · 1 Order Details
class OrderDetailsScreen extends ConsumerStatefulWidget {
  const OrderDetailsScreen({super.key, required this.orderId});

  final String orderId;

  @override
  ConsumerState<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends ConsumerState<OrderDetailsScreen> {
  bool _isAccepting = false;
  bool _isFetchingDetail = false;

  @override
  void initState() {
    super.initState();
    final hasOrder = ref
        .read(riderStateProvider)
        .heldOrders
        .any((o) => o.id == widget.orderId);
    _isFetchingDetail = !hasOrder && ref.read(appConfigProvider).isLiveApiEnabled;
    Future.microtask(() async {
      if (!mounted) return;
      try {
        await ref
            .read(riderStateProvider.notifier)
            .fetchOrderDetailAsync(widget.orderId);
      } finally {
        if (mounted && _isFetchingDetail) {
          setState(() => _isFetchingDetail = false);
        }
      }
    });
  }

  Future<void> _showRejectDialog(
    BuildContext context,
    WidgetRef ref,
    Order order,
  ) async {
    RejectReasonCode? selectedReason;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Reject Order'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Are you sure you want to reject this order?'),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Optional reason:',
                style: AppTypography.caption,
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final reason in RejectReasonCode.values)
                    ChoiceChip(
                      label: Text(reason.label),
                      selected: selectedReason == reason,
                      onSelected: (isSelected) {
                        setDialogState(
                          () => selectedReason = isSelected ? reason : null,
                        );
                      },
                    ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Yes, Reject'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && context.mounted) {
      if (!ref.read(riderStateProvider).isOnlineConnectivity) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Connect to the internet to continue.')),
        );
        return;
      }
      final res = await ref
          .read(riderStateProvider.notifier)
          .rejectOrderAsync(order.id, reason: selectedReason);
      if (res.success && context.mounted) {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(RoutePaths.orders);
        }
      } else if (!res.success && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res.errorMessage ?? 'Unable to reject order.')),
        );
      }
    }
  }

  Future<void> _handleMarkDelivered(
    BuildContext context,
    WidgetRef ref,
    Order order,
  ) async {
    if (order.requiresOtp) {
      await _showVerifyDeliveryOtpSheet(context, ref, order);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Delivery'),
        content: Text('Mark order ${order.displayNumber} as delivered?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm Delivery'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final res = await ref
        .read(riderStateProvider.notifier)
        .verifyDeliveryOtpAsync(order.id, null);
    if (!context.mounted) return;
    if (res.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Order delivered!')),
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(RoutePaths.orders);
      }
      return;
    }
    if (res.errorCode == 'INVALID_TRANSITION') {
      await ref
          .read(riderStateProvider.notifier)
          .fetchOrderDetailAsync(order.id);
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.errorMessage ?? 'Unable to complete delivery.'),
      ),
    );
  }

  Future<void> _showVerifyDeliveryOtpSheet(
    BuildContext context,
    WidgetRef ref,
    Order order,
  ) async {
    final outcome = await showModalBottomSheet<_OtpSheetOutcome>(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      builder: (ctx) => _VerifyDeliveryOtpSheet(orderId: order.id),
    );
    if (!context.mounted || outcome == null) return;
    if (outcome.delivered) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Order delivered!')),
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(RoutePaths.orders);
      }
      return;
    }
    if (outcome.invalidTransition) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            outcome.message ?? 'Delivery state changed. Refreshing order.',
          ),
        ),
      );
      await ref
          .read(riderStateProvider.notifier)
          .fetchOrderDetailAsync(order.id);
    }
  }

  Widget _primaryCtaForOrder(BuildContext context, WidgetRef ref, Order order) {
    final notifier = ref.read(riderStateProvider.notifier);

    switch (order.status) {
      case OrderStatus.assigned:
        return BottomActionBar(
          primaryLabel: _isAccepting ? 'Accepting...' : 'Accept Order',
          onPrimary: _isAccepting
              ? null
              : () async {
                  setState(() => _isAccepting = true);
                  try {
                    final res = await notifier.acceptOrderAsync(order.id);
                    if (!context.mounted) return;
                    if (res.success) {
                      context.pushReplacement(RoutePaths.orderAccepted(order.id));
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            res.errorMessage ?? 'Unable to accept order.',
                          ),
                        ),
                      );
                    }
                  } finally {
                    if (mounted) setState(() => _isAccepting = false);
                  }
                },
          secondaryLabel: 'Reject Order',
          onSecondary: _isAccepting
              ? null
              : () => _showRejectDialog(context, ref, order),
        );
      case OrderStatus.accepted:
        return BottomActionBar(
          primaryLabel: 'Navigate to Restaurant',
          onPrimary: () =>
              context.push(RoutePaths.navigateRestaurant(order.id)),
        );
      case OrderStatus.reachedRestaurant:
        return BottomActionBar(
          primaryLabel: 'Confirm Pickup',
          onPrimary: () => context.push(RoutePaths.pickupConfirmationFor(order.id)),
        );
      case OrderStatus.pickedUp:
        if (order.apiStatus == DeliveryStatus.outForDelivery) {
          return BottomActionBar(
            primaryLabel: 'Mark as Delivered',
            onPrimary: () => _handleMarkDelivered(context, ref, order),
            secondaryLabel: 'Navigate to Customer',
            onSecondary: () =>
                context.push(RoutePaths.navigateCustomerFor(order.id)),
          );
        }
        return BottomActionBar(
          primaryLabel: 'I Have Reached Customer',
          onPrimary: () async {
            final res = await notifier.markReachedCustomerAsync(order.id);
            if (!context.mounted) return;
            if (res.success) {
              context.push(RoutePaths.deliveryOtp(order.id));
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(res.errorMessage ?? 'Unable to update status.'),
                ),
              );
            }
          },
          secondaryLabel: 'Navigate to Customer',
          onSecondary: () =>
              context.push(RoutePaths.navigateCustomerFor(order.id)),
        );
      case OrderStatus.reachedCustomer:
        return BottomActionBar(
          primaryLabel: 'Mark as Delivered',
          onPrimary: () => _handleMarkDelivered(context, ref, order),
        );
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(riderStateProvider);
    final config = ref.watch(appConfigProvider);
    final order =
        state.heldOrders.where((o) => o.id == widget.orderId).firstOrNull;

    if (order == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Order Details')),
        body: _isFetchingDetail
            ? const OrderDetailSkeleton()
            : const EmptyStateView(
                icon: Icons.receipt_long_outlined,
                title: 'Order not available',
                subtitle: 'This order is no longer active on your list.',
              ),
      );
    }

    final showCustomerCall = OrderStateMachine.canCallCustomer(order.status);
    final restaurantTitle = order.restaurantName ?? config.restaurantName;
    final restaurantAddr =
        order.restaurantAddress ?? config.restaurantAddress;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Details'),
        actions: [
          IconButton(
            tooltip: 'Help',
            icon: const Icon(Icons.help_outline_rounded),
            onPressed: () => context.push(RoutePaths.helpSupport),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref
              .read(riderStateProvider.notifier)
              .fetchOrderDetailAsync(widget.orderId);
        },
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Order ID', style: AppTypography.caption),
                          Text(order.displayNumber, style: AppTypography.h1),
                          const SizedBox(height: 2),
                          Text(
                            order.paymentType == PaymentType.cod
                                ? 'Order Type: COD'
                                : 'Order Type: Prepaid',
                            style: AppTypography.caption,
                          ),
                          if (order.assignedAt != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              'Assigned: ${AppFormatters.dateTime(order.assignedAt!)}',
                              style: AppTypography.caption,
                            ),
                          ],
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        OrderStatusChip(status: order.status),
                        const SizedBox(height: AppSpacing.xs),
                        PaymentBadge(paymentType: order.paymentType),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.storefront_outlined,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Pickup From', style: AppTypography.caption),
                          const SizedBox(height: 2),
                          Text(restaurantTitle, style: AppTypography.title),
                          const SizedBox(height: 2),
                          Text(restaurantAddr, style: AppTypography.caption),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Customer', style: AppTypography.caption),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                order.customerName,
                                style: AppTypography.title,
                              ),
                              if (showCustomerCall &&
                                  order.customerPhone != null &&
                                  order.customerPhone!.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    order.customerPhone!,
                                    style: AppTypography.caption,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        // @req FR-CALL-01 Call icon hidden before acceptance
                        if (showCustomerCall)
                          IconButton(
                            tooltip: 'Call Customer',
                            icon: const Icon(
                              Icons.phone_outlined,
                              color: AppColors.primary,
                            ),
                            onPressed: () async {
                              final phone = ref
                                  .read(riderStateProvider.notifier)
                                  .fetchCustomerPhoneForCall(order.id);
                              if (phone == null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Connect to the internet to continue.',
                                    ),
                                  ),
                                );
                                return;
                              }
                              await const UrlExternalLauncher()
                                  .openUrl('tel:$phone');
                            },
                          ),
                      ],
                    ),
                    const Divider(height: AppSpacing.lg),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Delivery Address',
                                style: AppTypography.caption,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                order.deliveryAddress,
                                style: AppTypography.body,
                              ),
                              if (order.pickupDistanceKm > 0 ||
                                  order.dropDistanceKm > 0) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'Pickup: ${AppFormatters.distanceKm(order.pickupDistanceKm)} (${order.pickupEtaMin} min) • Drop: ${AppFormatters.distanceKm(order.dropDistanceKm)} (${order.dropEtaMin} min)',
                                  style: AppTypography.caption,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.location_on_outlined,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                    if (order.orderNote != null &&
                        order.orderNote!.isNotEmpty) ...[
                      const Divider(height: AppSpacing.lg),
                      Text('Order Note', style: AppTypography.caption),
                      const SizedBox(height: 4),
                      Text(order.orderNote!, style: AppTypography.body),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text('Order Summary', style: AppTypography.title),
                        const Spacer(),
                        if (order.items.isNotEmpty)
                          Text(
                            '${order.items.fold<int>(0, (s, i) => s + i.quantity)} items',
                            style: AppTypography.caption,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (order.items.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          'Item breakdown not provided for this order.',
                          style: AppTypography.caption,
                        ),
                      )
                    else
                      for (final item in order.items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${item.quantity} x ${item.displayName}',
                                      style: AppTypography.body,
                                    ),
                                  ),
                                  Text(
                                    AppFormatters.currency(item.lineTotal),
                                    style: AppTypography.bodyMedium,
                                  ),
                                ],
                              ),
                              if (item.modifiers.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    item.modifiers.join(', '),
                                    style: AppTypography.caption,
                                  ),
                                ),
                              if (item.lineNote != null &&
                                  item.lineNote!.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    'Note: ${item.lineNote}',
                                    style: AppTypography.caption,
                                  ),
                                ),
                            ],
                          ),
                        ),
                    const Divider(height: AppSpacing.md),
                    if (order.subtotal > 0) ...[
                      Row(
                        children: [
                          const Expanded(
                            child: Text('Subtotal', style: AppTypography.body),
                          ),
                          Text(
                            AppFormatters.currency(order.subtotal),
                            style: AppTypography.bodyMedium,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                    ],
                    if (order.taxTotal > 0) ...[
                      Row(
                        children: [
                          const Expanded(
                            child: Text('Taxes', style: AppTypography.body),
                          ),
                          Text(
                            AppFormatters.currency(order.taxTotal),
                            style: AppTypography.bodyMedium,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                    ],
                    if (order.discountTotal > 0) ...[
                      Row(
                        children: [
                          const Expanded(
                            child: Text('Discount', style: AppTypography.body),
                          ),
                          Text(
                            '-${AppFormatters.currency(order.discountTotal)}',
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.successText,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                    ],
                    Row(
                      children: [
                        const Expanded(
                          child:
                              Text('Delivery Charge', style: AppTypography.body),
                        ),
                        Text(
                          AppFormatters.currency(order.deliveryCharge),
                          style: AppTypography.bodyMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Expanded(
                          child: Text('Total Amount', style: AppTypography.title),
                        ),
                        Text(
                          AppFormatters.currency(order.totalAmount),
                          style: AppTypography.title,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (order.acceptedAt != null ||
                order.pickedUpAt != null ||
                order.outForDeliveryAt != null) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Status Timeline', style: AppTypography.title),
                      const SizedBox(height: AppSpacing.xs),
                      if (order.assignedAt != null)
                        _TimelineLine(
                          label: 'Assigned',
                          time: AppFormatters.dateTime(order.assignedAt!),
                        ),
                      if (order.acceptedAt != null)
                        _TimelineLine(
                          label: 'Accepted',
                          time: AppFormatters.dateTime(order.acceptedAt!),
                        ),
                      if (order.pickedUpAt != null)
                        _TimelineLine(
                          label: 'Picked Up',
                          time: AppFormatters.dateTime(order.pickedUpAt!),
                        ),
                      if (order.outForDeliveryAt != null)
                        _TimelineLine(
                          label: 'Out for Delivery',
                          time:
                              AppFormatters.dateTime(order.outForDeliveryAt!),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            if (order.paymentType == PaymentType.cod)
              Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.warningBg,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.payments_outlined,
                      color: AppColors.warningText,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        'Cash on Delivery: Collect ${AppFormatters.currency(order.codAmount)} from customer',
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.warningText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (order.status != OrderStatus.assigned) ...[
              QuickActionsRow(order: order),
              const SizedBox(height: AppSpacing.sm),
            ],
            SafetyFooter(supportPhone: config.supportPhone),
          ],
        ),
      ),
      bottomNavigationBar: _primaryCtaForOrder(context, ref, order),
    );
  }
}

class _TimelineLine extends StatelessWidget {
  const _TimelineLine({required this.label, required this.time});

  final String label;
  final String time;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppTypography.caption)),
          Text(time, style: AppTypography.bodyMedium),
        ],
      ),
    );
  }
}

class _OtpSheetOutcome {
  const _OtpSheetOutcome({
    this.delivered = false,
    this.invalidTransition = false,
    this.message,
  });

  final bool delivered;
  final bool invalidTransition;
  final String? message;
}

class _VerifyDeliveryOtpSheet extends ConsumerStatefulWidget {
  const _VerifyDeliveryOtpSheet({required this.orderId});

  final String orderId;

  @override
  ConsumerState<_VerifyDeliveryOtpSheet> createState() =>
      _VerifyDeliveryOtpSheetState();
}

class _VerifyDeliveryOtpSheetState
    extends ConsumerState<_VerifyDeliveryOtpSheet> {
  final TextEditingController _otpController = TextEditingController();
  bool _isSubmitting = false;
  String? _errorText;

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final enteredOtp = _otpController.text.trim();
    if (_isSubmitting || enteredOtp.length != 4) return;
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });
    final res = await ref
        .read(riderStateProvider.notifier)
        .verifyDeliveryOtpAsync(widget.orderId, enteredOtp);
    if (!mounted) return;
    if (res.success) {
      Navigator.pop(context, const _OtpSheetOutcome(delivered: true));
      return;
    }
    if (res.errorCode == 'OTP_LOCKED') {
      _otpController.clear();
      setState(() {
        _isSubmitting = false;
        _errorText = res.errorMessage ??
            'Too many attempts. Try again later or contact the restaurant.';
      });
      return;
    }
    if (res.errorCode == 'INVALID_OTP') {
      _otpController.clear();
      setState(() {
        _isSubmitting = false;
        _errorText = res.attemptsLeft != null
            ? 'Invalid OTP. Attempts left: ${res.attemptsLeft}'
            : 'Invalid OTP. Please ask the customer to check their order screen.';
      });
      return;
    }
    if (res.errorCode == 'INVALID_TRANSITION') {
      Navigator.pop(
        context,
        _OtpSheetOutcome(
          invalidTransition: true,
          message: res.errorMessage,
        ),
      );
      return;
    }
    setState(() {
      _isSubmitting = false;
      _errorText = res.errorMessage ?? 'Network error. Please try again.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final canSubmit = !_isSubmitting && _otpController.text.length == 4;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Verify Delivery OTP', style: AppTypography.h2),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Ask the customer for the 4-digit OTP shown in their order.',
            style: AppTypography.body.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _otpController,
            autofocus: true,
            enabled: !_isSubmitting,
            keyboardType: TextInputType.number,
            maxLength: 4,
            textAlign: TextAlign.center,
            style: AppTypography.h1,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              hintText: '----',
              counterText: '',
              errorText: _errorText,
            ),
            onChanged: (_) {
              setState(() {
                if (_errorText != null) _errorText = null;
              });
            },
          ),
          const SizedBox(height: AppSpacing.md),
          ElevatedButton(
            onPressed: canSubmit ? _submit : null,
            child: _isSubmitting
                ? const InlineLoadingDots(color: AppColors.onPrimary)
                : const Text('Confirm Delivery'),
          ),
          const SizedBox(height: AppSpacing.xs),
          TextButton(
            onPressed: _isSubmitting ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
}
