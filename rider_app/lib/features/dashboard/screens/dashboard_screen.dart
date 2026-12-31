import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rider_app/core/router/route_paths.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/core/utils/formatters.dart';
import 'package:rider_app/core/widgets/brand_illustrations.dart';
import 'package:rider_app/core/widgets/skeleton_loader.dart';
import 'package:rider_app/core/widgets/status_chip.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';
import 'package:rider_app/data/models/order.dart';
import 'package:rider_app/data/models/rider.dart';

// @req UI-DASH-01 @req FR-DASH-01..10 Part 1 · 2.1 / 2.2 / 2.3 Dashboard
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _isTogglingStatus = false;
  bool _isInitialLoading = false;

  @override
  void initState() {
    super.initState();
    final initialState = ref.read(riderStateProvider);
    _isInitialLoading = initialState.rider.id.isEmpty &&
        initialState.heldOrders.isEmpty &&
        ref.read(appConfigProvider).isLiveApiEnabled;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final notifier = ref.read(riderStateProvider.notifier);
      try {
        await notifier.syncLocationPermissionAsync();
        await notifier.refreshProfileAsync();
        await notifier.refreshOrdersAsync();
      } finally {
        if (mounted && _isInitialLoading) {
          setState(() => _isInitialLoading = false);
        }
      }
    });
  }

  Future<void> _handleGoOnline(BuildContext context) async {
    if (_isTogglingStatus) return;
    final notifier = ref.read(riderStateProvider.notifier);
    await notifier.syncLocationPermissionAsync();
    if (!context.mounted) return;

    final state = ref.read(riderStateProvider);
    if (!state.hasLocationPermissionForOnline) {
      context.push(RoutePaths.locationDisclosure);
      return;
    }
    setState(() => _isTogglingStatus = true);
    try {
      final res = await notifier.tryGoOnlineAsync();
      if (!res.success && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res.errorMessage ?? 'Unable to go online.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isTogglingStatus = false);
    }
  }

  Future<void> _handleGoOfflineTap(BuildContext context) async {
    final state = ref.read(riderStateProvider);
    if (state.heldOrders.any((o) => o.isNonTerminal)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Complete your active delivery first.')),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Go offline?'),
        content: const Text('You will stop receiving new orders.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Go Offline'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      final res =
          await ref.read(riderStateProvider.notifier).tryGoOfflineAsync();
      if (!res.success && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res.errorMessage ?? 'Unable to go offline.')),
        );
      }
    }
  }

  void _openOrderWorkflow(BuildContext context, Order order) {
    switch (order.status) {
      case OrderStatus.assigned:
        context.push(RoutePaths.orderDetails(order.id));
      case OrderStatus.accepted:
        context.push(RoutePaths.navigateRestaurant(order.id));
      case OrderStatus.reachedRestaurant:
        context.push(RoutePaths.pickupConfirmationFor(order.id));
      case OrderStatus.pickedUp:
        context.push(RoutePaths.navigateCustomerFor(order.id));
      case OrderStatus.reachedCustomer:
        context.push(RoutePaths.deliveryOtp(order.id));
      default:
        context.push(RoutePaths.orderDetails(order.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(riderStateProvider);
    final nowUtc = ref.watch(appClockProvider).nowUtc();
    final isOnline = state.workStatus == WorkStatus.online;
    final currentOrder = state.currentOrder;
    final moreCount = (state.heldOrders.length - 1).clamp(0, 1);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded),
          tooltip: 'Menu',
          onPressed: () => Scaffold.maybeOf(context)?.openDrawer(),
        ),
        title: WorkStatusPill(
          workStatus: state.workStatus,
          onTap: () {
            if (isOnline) {
              _handleGoOfflineTap(context);
            } else {
              _handleGoOnline(context);
            }
          },
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => context.push(RoutePaths.notifications),
            icon: Badge(
              isLabelVisible: state.unreadNotificationsCount > 0,
              label: Text('${state.unreadNotificationsCount}'),
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: (_isInitialLoading && state.rider.id.isEmpty && state.heldOrders.isEmpty)
          ? const DashboardSkeleton()
          : RefreshIndicator(
              onRefresh: () async {
                final notifier = ref.read(riderStateProvider.notifier);
                await notifier.refreshProfileAsync();
                await notifier.refreshOrdersAsync();
              },
              child: !isOnline
            ? ListView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                children: [
                  const SizedBox(height: AppSpacing.xxl),
                  const Center(
                    child: BrandScooterIllustration(size: 120),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'You are offline',
                    style: AppTypography.h2,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Go online to start receiving orders',
                    style: AppTypography.body.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  ElevatedButton(
                    onPressed:
                        _isTogglingStatus ? null : () => _handleGoOnline(context),
                    child: Text(
                      _isTogglingStatus ? 'Going Online...' : 'Go Online',
                    ),
                  ),
                ],
              )
            : ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  Text(
                    'Hello, ${state.rider.firstName}',
                    style: AppTypography.h1,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Ready to deliver!',
                    style: AppTypography.body.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _ActiveDeliveryCard(
                    order: currentOrder,
                    moreCount: moreCount,
                    onViewDetails: currentOrder == null
                        ? null
                        : () => _openOrderWorkflow(context, currentOrder),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: _DashboardStatTile(
                          title: 'New / Assigned',
                          value: '${state.assignedOrders.length}',
                          onView: () => context.go(RoutePaths.orders),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _DashboardStatTile(
                          title: 'Accepted / Active',
                          value: '${state.activeAcceptedOrders.length}',
                          onView: () => context.go(RoutePaths.orders),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Today's Summary", style: AppTypography.title),
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Deliveries',
                                      style: AppTypography.caption,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${state.completedTodayCountAt(nowUtc)}',
                                      style: AppTypography.h2,
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Earnings',
                                      style: AppTypography.caption,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      AppFormatters.currency(
                                        state.earningsTodayAt(nowUtc),
                                      ),
                                      style: AppTypography.h2.copyWith(
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _ActiveDeliveryCard extends StatelessWidget {
  const _ActiveDeliveryCard({
    required this.order,
    required this.moreCount,
    this.onViewDetails,
  });

  final Order? order;
  final int moreCount;
  final VoidCallback? onViewDetails;

  @override
  Widget build(BuildContext context) {
    if (order == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Active Delivery', style: AppTypography.title),
                    const SizedBox(height: AppSpacing.xs),
                    Text('No active delivery', style: AppTypography.bodyMedium),
                    const SizedBox(height: 2),
                    Text(
                      'Waiting for new orders',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const BrandScooterIllustration(size: 56, withCircleBg: false),
            ],
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.successBg.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.35)),
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Active Delivery', style: AppTypography.caption),
              const Spacer(),
              OrderStatusChip(status: order!.status),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Text(order!.displayNumber, style: AppTypography.h2),
              if (moreCount > 0) ...[
                const SizedBox(width: AppSpacing.xs),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Text(
                    '+$moreCount more',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              TextButton(
                onPressed: onViewDetails,
                child: const Text('View Details >'),
              ),
            ],
          ),
          Text(
            order!.locality.isNotEmpty &&
                    order!.locality != 'Delivery address'
                ? '${order!.customerName} • ${order!.locality}'
                : order!.customerName,
            style: AppTypography.bodyMedium,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (order!.status == OrderStatus.accepted) ...[
            const SizedBox(height: 4),
            Text(
              'Order accepted — tap View Details to navigate to restaurant',
              style: AppTypography.caption.copyWith(
                color: AppColors.successText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DashboardStatTile extends StatelessWidget {
  const _DashboardStatTile({
    required this.title,
    required this.value,
    required this.onView,
  });

  final String title;
  final String value;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTypography.caption),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Text(value, style: AppTypography.h1),
                const Spacer(),
                TextButton(
                  onPressed: onView,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: const Text('View'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
