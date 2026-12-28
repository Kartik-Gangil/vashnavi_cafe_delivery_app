import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rider_app/core/router/route_paths.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/core/utils/formatters.dart';
import 'package:rider_app/core/widgets/bottom_action_bar.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';

// @req UI-ORD-03 Merged Part 1 · 3.4 & 3.6 Order Accepted Screen
class OrderAcceptedScreen extends ConsumerWidget {
  const OrderAcceptedScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(riderStateProvider);
    final config = ref.watch(appConfigProvider);
    final order = state.heldOrders.where((o) => o.id == orderId).firstOrNull;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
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
                'Order Accepted!',
                style: AppTypography.h1,
                textAlign: TextAlign.center,
              ),
              if (order != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Order ${order.displayNumber}',
                  style: AppTypography.h3,
                ),
              ],
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Head to the restaurant and confirm pickup.',
                style: AppTypography.body.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xl),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Restaurant', style: AppTypography.caption),
                    const SizedBox(height: 4),
                    Text(order?.restaurantName ?? config.restaurantName, style: AppTypography.title),
                    if (order != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${AppFormatters.distanceKm(order.pickupDistanceKm)} away',
                        style: AppTypography.body.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextButton(
                onPressed: () =>
                    context.pushReplacement(RoutePaths.orderDetails(orderId)),
                child: const Text('View Order Details'),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        primaryLabel: 'Start Navigation',
        onPrimary: () =>
            context.pushReplacement(RoutePaths.navigateRestaurant(orderId)),
        secondaryLabel: 'Go to Dashboard',
        onSecondary: () => context.go(RoutePaths.home),
      ),
    );
  }
}
