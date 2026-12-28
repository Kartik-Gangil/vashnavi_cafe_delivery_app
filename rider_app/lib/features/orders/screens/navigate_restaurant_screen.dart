import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rider_app/core/router/route_paths.dart';
import 'package:rider_app/core/services/maps_launcher.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/core/utils/formatters.dart';
import 'package:rider_app/core/widgets/bottom_action_bar.dart';
import 'package:rider_app/core/widgets/brand_illustrations.dart';
import 'package:rider_app/core/widgets/state_views.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';
import 'package:rider_app/data/models/rider.dart';
import 'package:rider_app/features/orders/widgets/quick_actions_row.dart';

// @req UI-MAP-01 @req UI-FLOW-01 Part 2 · 2 Navigate to Restaurant
class NavigateRestaurantScreen extends ConsumerWidget {
  const NavigateRestaurantScreen({super.key, required this.orderId});

  final String orderId;

  Future<void> _openMaps(BuildContext context, WidgetRef ref) async {
    final config = ref.read(appConfigProvider);
    final pref = ref.read(riderStateProvider).preferredNavApp;
    final order = ref.read(riderStateProvider).heldOrders.where((o) => o.id == orderId).firstOrNull;
    final address = order?.restaurantAddress ?? config.restaurantAddress;
    final query = Uri.encodeComponent(address);
    final url = pref == PreferredNavApp.googleMaps
        ? 'https://www.google.com/maps/dir/?api=1&destination=$query'
        : 'geo:0,0?q=$query';
    final launched = await const UrlExternalLauncher().openUrl(url);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Destination: $address')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(riderStateProvider);
    final config = ref.watch(appConfigProvider);
    final order = state.heldOrders.where((o) => o.id == orderId).firstOrNull;

    if (order == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Go to Restaurant')),
        body: const EmptyStateView(
          icon: Icons.directions_bike_outlined,
          title: 'Order not active',
          subtitle: 'Return to Dashboard to check your orders.',
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        title: Column(
          children: [
            const Text(
              'Go to Restaurant',
              style: TextStyle(
                color: AppColors.onPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '${order.restaurantName ?? config.restaurantName} • ${AppFormatters.distanceKm(order.pickupDistanceKm)} away',
              style: const TextStyle(
                color: AppColors.onPrimary,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          MapPreviewCard(
            destinationLabel: order.restaurantName ?? config.restaurantName,
            isCustomerLeg: false,
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          AppFormatters.distanceKm(order.pickupDistanceKm),
                          style: AppTypography.h2,
                        ),
                        Text('Distance', style: AppTypography.caption),
                      ],
                    ),
                  ),
                  Container(width: 1, height: 36, color: AppColors.border),
                  Expanded(
                    child: Column(
                      children: [
                        Text('${order.pickupEtaMin} min',
                            style: AppTypography.h2),
                        Text('Est. Time', style: AppTypography.caption),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          QuickActionsRow(order: order),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        primaryLabel: 'I Have Reached',
        onPrimary: () => context.push(RoutePaths.reachedRestaurantFor(order.id)),
        secondaryLabel: 'Open in Maps',
        onSecondary: () => _openMaps(context, ref),
      ),
    );
  }
}
