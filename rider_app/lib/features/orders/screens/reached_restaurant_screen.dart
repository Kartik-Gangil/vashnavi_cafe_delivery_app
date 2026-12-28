import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rider_app/core/router/route_paths.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/core/widgets/bottom_action_bar.dart';
import 'package:rider_app/core/widgets/brand_illustrations.dart';
import 'package:rider_app/core/widgets/status_chip.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';

// @req FR-FLOW-07 @req FR-STACK-03 Part 2 · 3 Reached Restaurant & N10 stacked arrival
class ReachedRestaurantScreen extends ConsumerWidget {
  const ReachedRestaurantScreen({super.key, this.orderId});

  final String? orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(riderStateProvider);
    final config = ref.watch(appConfigProvider);
    final accepted = state.acceptedOrders;
    final firstOrder = (orderId != null
            ? accepted.where((o) => o.id == orderId).firstOrNull
            : null) ??
        (accepted.isNotEmpty ? accepted.first : null);
    final restName = firstOrder?.restaurantName ?? config.restaurantName;
    final restAddress = firstOrder?.restaurantAddress ?? config.restaurantAddress;

    return Scaffold(
      appBar: AppBar(title: const Text('Reached Restaurant')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            const SizedBox(height: AppSpacing.md),
            const StorefrontPlaceholderIllustration(),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'You have reached\n$restName',
              style: AppTypography.h2,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.md),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    const Icon(Icons.location_on_outlined,
                        color: AppColors.primary),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        restAddress,
                        style: AppTypography.body,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (accepted.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  accepted.length > 1
                      ? 'Confirming arrival for ${accepted.length} orders:'
                      : 'Order at restaurant:',
                  style: AppTypography.title,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              for (final order in accepted)
                Card(
                  margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: ListTile(
                    title: Text(order.displayNumber, style: AppTypography.title),
                    subtitle: Text(order.customerName),
                    trailing: OrderStatusChip(status: order.status),
                  ),
                ),
            ],
            const SizedBox(height: AppSpacing.sm),
            TextButton.icon(
              onPressed: () => context.push(RoutePaths.helpSupport),
              icon: const Icon(Icons.headset_mic_outlined),
              label: const Text('Need Help?'),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        primaryLabel: 'Confirm Arrival',
        onPrimary: accepted.isEmpty
            ? null
            : () {
                ref
                    .read(riderStateProvider.notifier)
                    .markAllReachedRestaurant();
                context.pushReplacement(firstOrder != null ? RoutePaths.pickupConfirmationFor(firstOrder.id) : RoutePaths.pickupConfirmation);
              },
      ),
    );
  }
}
