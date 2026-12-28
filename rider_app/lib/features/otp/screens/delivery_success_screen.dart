import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rider_app/core/router/route_paths.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/core/utils/formatters.dart';
import 'package:rider_app/core/widgets/bottom_action_bar.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';

// @req UI-DONE-01 @req DEC-20 @req FR-EARN-06 @req FR-OTP-09 Part 2 · 7 Delivery Success
class DeliverySuccessScreen extends ConsumerWidget {
  const DeliverySuccessScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(riderStateProvider);
    final order = ref.read(riderStateProvider.notifier).findOrderById(orderId);
    final nextStop = state.currentStop;

    return Scaffold(
      appBar: AppBar(title: const Text('Delivery Successful')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          children: [
            const SizedBox(height: AppSpacing.md),
            Container(
              width: 84,
              height: 84,
              decoration: const BoxDecoration(
                color: AppColors.successBg,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_outline_rounded,
                size: 52,
                color: AppColors.success,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Order Delivered!',
              style: AppTypography.h1,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Thank you for completing the delivery.',
              style: AppTypography.body.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            if (order != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.successBg.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Order ID', style: AppTypography.caption),
                            Text(order.displayNumber, style: AppTypography.h2),
                          ],
                        ),
                        const Spacer(),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            // @req DEC-20 "Earned", not "Paid to you"
                            Text('Earned', style: AppTypography.caption),
                            Text(
                              AppFormatters.currency(order.earnings.total),
                              style: AppTypography.h2.copyWith(
                                color: AppColors.successText,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const Divider(height: AppSpacing.lg),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Base Fare', style: AppTypography.caption),
                        Text(
                          AppFormatters.currency(order.earnings.baseFare),
                          style: AppTypography.caption,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Distance Pay', style: AppTypography.caption),
                        Text(
                          AppFormatters.currency(order.earnings.distancePay),
                          style: AppTypography.caption,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            TextButton(
              onPressed: () => context.push(RoutePaths.historyDetail(orderId)),
              child: const Text('View Order Details'),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        // @req FR-OTP-09 Next delivery CTA when another stacked order is pending
        primaryLabel: nextStop != null
            ? 'Next delivery: ${nextStop.displayNumber}'
            : 'Back to Dashboard',
        onPrimary: () {
          if (nextStop != null) {
            context.pushReplacement(RoutePaths.navigateCustomerFor(nextStop.id));
          } else {
            context.go(RoutePaths.home);
          }
        },
        secondaryLabel: nextStop != null ? 'Back to Dashboard' : null,
        onSecondary: nextStop != null ? () => context.go(RoutePaths.home) : null,
      ),
    );
  }
}
