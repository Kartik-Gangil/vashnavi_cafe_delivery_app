import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rider_app/core/router/route_paths.dart';
import 'package:rider_app/core/services/maps_launcher.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/core/utils/formatters.dart';
import 'package:rider_app/core/widgets/bottom_action_bar.dart';
import 'package:rider_app/core/widgets/brand_illustrations.dart';
import 'package:rider_app/core/widgets/skeleton_loader.dart';
import 'package:rider_app/core/widgets/state_views.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';
import 'package:rider_app/data/models/rider.dart';
import 'package:rider_app/features/orders/widgets/quick_actions_row.dart';

// @req UI-MAP-01 @req UI-FLOW-01 Part 2 · 2 Navigate to Restaurant
class NavigateRestaurantScreen extends ConsumerStatefulWidget {
  const NavigateRestaurantScreen({super.key, required this.orderId});

  final String orderId;

  @override
  ConsumerState<NavigateRestaurantScreen> createState() =>
      _NavigateRestaurantScreenState();
}

class _NavigateRestaurantScreenState
    extends ConsumerState<NavigateRestaurantScreen> {
  bool _isFetchingDetail = false;

  @override
  void initState() {
    super.initState();
    final hasOrder = ref
        .read(riderStateProvider)
        .heldOrders
        .any((o) => o.id == widget.orderId);
    _isFetchingDetail = !hasOrder && ref.read(appConfigProvider).isLiveApiEnabled;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      try {
        await ref.read(riderStateProvider.notifier).fetchOrderDetailAsync(
              widget.orderId,
            );
      } finally {
        if (mounted && _isFetchingDetail) {
          setState(() => _isFetchingDetail = false);
        }
      }
    });
  }

  Future<void> _openMaps(BuildContext context) async {
    final config = ref.read(appConfigProvider);
    final pref = ref.read(riderStateProvider).preferredNavApp;
    final order = ref
        .read(riderStateProvider)
        .heldOrders
        .where((o) => o.id == widget.orderId)
        .firstOrNull;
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
  Widget build(BuildContext context) {
    final state = ref.watch(riderStateProvider);
    final config = ref.watch(appConfigProvider);
    final order =
        state.heldOrders.where((o) => o.id == widget.orderId).firstOrNull;

    if (order == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Go to Restaurant')),
        body: _isFetchingDetail
            ? const OrderDetailSkeleton()
            : const EmptyStateView(
                icon: Icons.directions_bike_outlined,
                title: 'Order not active',
                subtitle: 'Return to Dashboard to check your orders.',
              ),
      );
    }

    final restName = order.restaurantName ?? config.restaurantName;
    final restAddress = order.restaurantAddress ?? config.restaurantAddress;
    final hasDistance = order.pickupDistanceKm > 0;
    final hasEta = order.pickupEtaMin > 0;
    final totalItems = order.items.fold<int>(0, (sum, i) => sum + i.quantity);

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
              hasDistance
                  ? '$restName • ${AppFormatters.distanceKm(order.pickupDistanceKm)} away'
                  : '$restName • ${order.displayNumber}',
              style: const TextStyle(
                color: AppColors.onPrimary,
                fontSize: 12,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref
            .read(riderStateProvider.notifier)
            .fetchOrderDetailAsync(widget.orderId),
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            MapPreviewCard(
              destinationLabel: restName,
              isCustomerLeg: false,
            ),
            const SizedBox(height: AppSpacing.md),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.store_mall_directory_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            restName,
                            style: AppTypography.title,
                          ),
                        ),
                        Text(
                          order.displayNumber,
                          style: AppTypography.caption.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      restAddress,
                      style: AppTypography.body.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      totalItems > 0
                          ? '$totalItems item${totalItems == 1 ? '' : 's'} to pick up'
                          : 'Order details will sync shortly',
                      style: AppTypography.caption,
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
                        children: [
                          Text(
                            hasDistance
                                ? AppFormatters.distanceKm(
                                    order.pickupDistanceKm,
                                  )
                                : '—',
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
                          Text(
                            hasEta ? '${order.pickupEtaMin} min' : '—',
                            style: AppTypography.h2,
                          ),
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
      ),
      bottomNavigationBar: BottomActionBar(
        primaryLabel: 'I Have Reached',
        onPrimary: () =>
            context.push(RoutePaths.reachedRestaurantFor(order.id)),
        secondaryLabel: 'Open in Maps',
        onSecondary: () => _openMaps(context),
      ),
    );
  }
}
