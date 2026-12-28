import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rider_app/core/router/route_paths.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/core/widgets/bottom_action_bar.dart';
import 'package:rider_app/core/widgets/brand_illustrations.dart';
import 'package:rider_app/core/widgets/state_views.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';
import 'package:rider_app/data/models/order.dart';

// @req FR-FLOW-07 @req FR-STACK-04 Part 2 · 4 Pickup Confirmation (per-order when stacked)
class PickupConfirmationScreen extends ConsumerStatefulWidget {
  const PickupConfirmationScreen({super.key, this.orderId});

  final String? orderId;

  @override
  ConsumerState<PickupConfirmationScreen> createState() =>
      _PickupConfirmationScreenState();
}

class _PickupConfirmationScreenState
    extends ConsumerState<PickupConfirmationScreen> {
  final Map<String, bool> _checked = {};

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(riderStateProvider);
    final readyForPickup = state.heldOrders
        .where((o) => o.status == OrderStatus.reachedRestaurant)
        .toList();
    final alreadyPicked = state.pickedUpOrders;

    if (readyForPickup.isEmpty && alreadyPicked.isNotEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Pickup Confirmation')),
        body: const EmptyStateView(
          icon: Icons.check_circle_outline,
          title: 'All orders picked up',
          subtitle: 'Proceed to deliver your orders.',
        ),
        bottomNavigationBar: BottomActionBar(
          primaryLabel: 'Navigate to Customer',
          onPrimary: () =>
              context.pushReplacement(alreadyPicked.isNotEmpty ? RoutePaths.navigateCustomerFor(alreadyPicked.first.id) : RoutePaths.navigateCustomer),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Pickup Confirmation')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          const Center(child: PickupBagIllustration()),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.successBg.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(AppRadii.lg),
            ),
            child: Column(
              children: [
                Text('Verify & Confirm Pickup', style: AppTypography.h2),
                const SizedBox(height: 4),
                Text(
                  'Verify the items and confirm pickup for each order.',
                  style: AppTypography.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final order in readyForPickup)
            Card(
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text('Order ID', style: AppTypography.caption),
                        const Spacer(),
                        Text(order.customerName,
                            style: AppTypography.bodyMedium),
                      ],
                    ),
                    Text(order.displayNumber, style: AppTypography.h2),
                    const Divider(height: AppSpacing.md),
                    for (final item in order.items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          '• ${item.quantity} x ${item.name}',
                          style: AppTypography.body,
                        ),
                      ),
                    const SizedBox(height: AppSpacing.xs),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _checked[order.id] ?? true,
                      onChanged: (v) =>
                          setState(() => _checked[order.id] = v ?? true),
                      title: const Text('Items verified with kitchen'),
                    ),
                    if (readyForPickup.length > 1)
                      ElevatedButton(
                        onPressed: (_checked[order.id] ?? true)
                            ? () async {
                                final res = await ref
                                    .read(riderStateProvider.notifier)
                                    .confirmPickupAsync(order.id);
                                if (!res.success && context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        res.errorMessage ??
                                            'Unable to confirm pickup.',
                                      ),
                                    ),
                                  );
                                }
                              }
                            : null,
                        child: Text('Confirm Pickup (${order.displayNumber})'),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: readyForPickup.length == 1
          ? BottomActionBar(
              primaryLabel: 'Confirm Pickup',
              onPrimary: (_checked[readyForPickup.first.id] ?? true)
                  ? () async {
                      final res = await ref
                          .read(riderStateProvider.notifier)
                          .confirmPickupAsync(readyForPickup.first.id);
                      if (!context.mounted) return;
                      if (res.success) {
                        context.pushReplacement(RoutePaths.navigateCustomerFor(readyForPickup.first.id));
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              res.errorMessage ?? 'Unable to confirm pickup.',
                            ),
                          ),
                        );
                      }
                    }
                  : null,
            )
          : (alreadyPicked.isNotEmpty
              ? BottomActionBar(
                  primaryLabel: 'Continue to Customer Route',
                  onPrimary: () =>
                      context.pushReplacement(alreadyPicked.isNotEmpty ? RoutePaths.navigateCustomerFor(alreadyPicked.first.id) : RoutePaths.navigateCustomer),
                )
              : null),
    );
  }
}
