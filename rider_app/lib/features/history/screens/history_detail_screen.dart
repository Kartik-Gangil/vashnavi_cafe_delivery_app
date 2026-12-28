import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rider_app/core/router/route_paths.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/core/utils/formatters.dart';
import 'package:rider_app/core/widgets/state_views.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';
import 'package:rider_app/data/models/order.dart';

// @req FR-HIST-03 @req FR-EARN-04 @req FR-EARN-06 Part 3 · 2 Order Details (History)
// First name only, NO customer phone number, rider earnings breakdown (not bill lines)
class HistoryDetailScreen extends ConsumerWidget {
  const HistoryDetailScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.read(riderStateProvider.notifier).findOrderById(orderId);

    if (order == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Order Details')),
        body: const EmptyStateView(
          icon: Icons.history_rounded,
          title: 'Order not found',
          subtitle: 'Could not locate this order in your history.',
        ),
      );
    }

    final eventTime =
        order.deliveredAt ?? order.cancelledAt ?? order.failedAt ?? order.createdAt;
    final bannerColor = order.status == OrderStatus.delivered
        ? AppColors.successBg
        : (order.status == OrderStatus.cancelled
            ? AppColors.dangerBg
            : AppColors.surfaceMuted);
    final bannerTextColor = order.status == OrderStatus.delivered
        ? AppColors.successText
        : (order.status == OrderStatus.cancelled
            ? AppColors.dangerText
            : AppColors.textPrimary);
    final statusHeadline = order.status == OrderStatus.delivered
        ? 'Delivered'
        : (order.status == OrderStatus.cancelled ? 'Cancelled' : 'Failed');
    final statusSubline = order.status == OrderStatus.delivered
        ? 'Order has been delivered successfully'
        : (order.cancelOrFailReason ?? 'Order did not complete');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Details'),
        actions: [
          IconButton(
            tooltip: 'Help & Support',
            icon: const Icon(Icons.help_outline_rounded),
            onPressed: () => context.push(RoutePaths.helpSupport),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: bannerColor,
              borderRadius: BorderRadius.circular(AppRadii.lg),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  order.status == OrderStatus.delivered
                      ? Icons.check_circle_rounded
                      : Icons.info_outline_rounded,
                  color: bannerTextColor,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        statusHeadline,
                        style: AppTypography.title.copyWith(
                          color: bannerTextColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        statusSubline,
                        style: AppTypography.body.copyWith(
                          color: bannerTextColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppFormatters.dateTime(eventTime),
                        style: AppTypography.caption.copyWith(
                          color: bannerTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Order Information', style: AppTypography.title),
                  const SizedBox(height: AppSpacing.sm),
                  _InfoRow(label: 'Order ID', value: order.displayNumber),
                  const SizedBox(height: 6),
                  _InfoRow(
                    label: 'Order Type',
                    value: order.paymentType == PaymentType.cod
                        ? 'COD'
                        : 'Prepaid',
                  ),
                  const Divider(height: AppSpacing.lg),
                  Text('Customer', style: AppTypography.caption),
                  const SizedBox(height: 4),
                  // @req FR-HIST-03 First name only, NO phone number
                  Text(
                    AppFormatters.firstName(order.customerName),
                    style: AppTypography.title,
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
                            Text(order.deliveryAddress,
                                style: AppTypography.body),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.location_on_outlined,
                        color: AppColors.primary,
                      ),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Earnings Breakdown', style: AppTypography.title),
                  const SizedBox(height: AppSpacing.sm),
                  _InfoRow(
                    label: 'Base Fare',
                    value: AppFormatters.currency(order.earnings.baseFare),
                  ),
                  const SizedBox(height: 6),
                  _InfoRow(
                    label: 'Distance Pay',
                    value: AppFormatters.currency(order.earnings.distancePay),
                  ),
                  if (order.earnings.adjustment != 0) ...[
                    const SizedBox(height: 6),
                    _InfoRow(
                      label: 'Payout Adjustment',
                      value: AppFormatters.currency(order.earnings.adjustment),
                    ),
                    if (order.earnings.adjustmentReason != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          order.earnings.adjustmentReason!,
                          style: AppTypography.caption,
                        ),
                      ),
                  ],
                  const Divider(height: AppSpacing.lg),
                  Row(
                    children: [
                      const Expanded(
                        child: Text('Total Earned', style: AppTypography.title),
                      ),
                      Text(
                        AppFormatters.currency(order.earnings.total),
                        style: AppTypography.h3.copyWith(
                          color: AppColors.successText,
                        ),
                      ),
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
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Distance', style: AppTypography.caption),
                        Text(
                          AppFormatters.distanceKm(order.dropDistanceKm),
                          style: AppTypography.title,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Time', style: AppTypography.caption),
                        Text(
                          '${order.deliveryDurationMin} min',
                          style: AppTypography.title,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label, style: AppTypography.body)),
        Text(value, style: AppTypography.bodyMedium),
      ],
    );
  }
}
