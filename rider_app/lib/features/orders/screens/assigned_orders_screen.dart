import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rider_app/core/router/route_paths.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/core/utils/formatters.dart';
import 'package:rider_app/core/widgets/skeleton_loader.dart';
import 'package:rider_app/core/widgets/state_views.dart';
import 'package:rider_app/core/widgets/status_chip.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';
import 'package:rider_app/data/models/order.dart';
import 'package:rider_app/data/models/rider.dart';

// @req UI-ORD-02 @req FR-ASSIGN-09 Part 1 · 3.1 / 3.2 Assigned Orders List & Empty State
class AssignedOrdersScreen extends ConsumerStatefulWidget {
  const AssignedOrdersScreen({super.key});

  @override
  ConsumerState<AssignedOrdersScreen> createState() =>
      _AssignedOrdersScreenState();
}

class _AssignedOrdersScreenState extends ConsumerState<AssignedOrdersScreen> {
  OrderStatus? _statusFilter;
  bool _isInitialLoading = false;

  @override
  void initState() {
    super.initState();
    final shouldShowSkeleton = ref.read(riderStateProvider).heldOrders.isEmpty &&
        ref.read(appConfigProvider).isLiveApiEnabled;
    _isInitialLoading = shouldShowSkeleton;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      try {
        await ref.read(riderStateProvider.notifier).refreshOrdersAsync();
      } finally {
        if (mounted && _isInitialLoading) {
          setState(() => _isInitialLoading = false);
        }
      }
    });
  }

  Future<void> _openFilterSheet(List<Order> held) async {
    final chosen = await showModalBottomSheet<OrderStatus?>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text('Filter Orders by Status', style: AppTypography.h3),
            ),
            ListTile(
              title: const Text('All Held Orders'),
              trailing: _statusFilter == null
                  ? const Icon(Icons.check, color: AppColors.primary)
                  : null,
              onTap: () => Navigator.pop(ctx, null),
            ),
            for (final status in {
              OrderStatus.assigned,
              OrderStatus.accepted,
              OrderStatus.reachedRestaurant,
              OrderStatus.pickedUp,
              OrderStatus.reachedCustomer,
            })
              ListTile(
                title: Text(AppStatusTokens.forStatus(status).label),
                trailing: _statusFilter == status
                    ? const Icon(Icons.check, color: AppColors.primary)
                    : null,
                onTap: () => Navigator.pop(ctx, status),
              ),
          ],
        ),
      ),
    );
    if (mounted) {
      setState(() => _statusFilter = chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(riderStateProvider);
    final orders = _statusFilter == null
        ? state.heldOrders
        : (_statusFilter == OrderStatus.pickedUp
            ? state.pickedUpOrders
            : state.heldOrders
                .where((o) => o.status == _statusFilter)
                .toList());

    return Scaffold(
      appBar: AppBar(
        title: Text('Assigned Orders (${orders.length})'),
        actions: [
          IconButton(
            tooltip: 'Filter by status',
            icon: Icon(
              Icons.filter_list_rounded,
              color: _statusFilter != null
                  ? AppColors.primary
                  : AppColors.textPrimary,
            ),
            onPressed: () => _openFilterSheet(state.heldOrders),
          ),
        ],
      ),
      body: Column(
        children: [
          if (state.heldOrders.isNotEmpty)
            Container(
              color: AppColors.surface,
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.xs,
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: Text('All (${state.heldOrders.length})'),
                      selected: _statusFilter == null,
                      onSelected: (_) => setState(() => _statusFilter = null),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    ChoiceChip(
                      label: Text('New (${state.assignedOrders.length})'),
                      selected: _statusFilter == OrderStatus.assigned,
                      onSelected: (_) => setState(
                        () => _statusFilter = OrderStatus.assigned,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    ChoiceChip(
                      label: Text('Accepted (${state.acceptedOrders.length})'),
                      selected: _statusFilter == OrderStatus.accepted,
                      onSelected: (_) => setState(
                        () => _statusFilter = OrderStatus.accepted,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    ChoiceChip(
                      label: Text(
                        'Picked Up (${state.pickedUpOrders.length})',
                      ),
                      selected: _statusFilter == OrderStatus.pickedUp,
                      onSelected: (_) => setState(
                        () => _statusFilter = OrderStatus.pickedUp,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                await ref
                    .read(riderStateProvider.notifier)
                    .refreshOrdersAsync();
              },
              child: (_isInitialLoading && orders.isEmpty)
                  ? const OrderListSkeleton()
                  : orders.isEmpty
                  ? ListView(
                      children: [
                        const SizedBox(height: AppSpacing.xxl),
                        EmptyStateView(
                          icon: Icons.assignment_outlined,
                          title: _statusFilter == null
                              ? 'No assigned orders'
                              : 'No matching orders',
                          subtitle: _statusFilter != null
                              ? 'Try switching back to All orders.'
                              : (state.workStatus == WorkStatus.offline
                                  ? 'Go online to start receiving orders'
                                  : 'You will get new orders here'),
                          actionLabel: _statusFilter != null
                              ? 'Show All'
                              : (state.workStatus == WorkStatus.offline
                                  ? 'Go Online'
                                  : null),
                          onAction: _statusFilter != null
                              ? () => setState(() => _statusFilter = null)
                              : (state.workStatus == WorkStatus.offline
                                  ? () => context.go(RoutePaths.home)
                                  : null),
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      itemCount: orders.length + 1,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        if (index == orders.length) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.refresh_rounded,
                                  size: 16,
                                  color: AppColors.iconMuted,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Pull down to refresh',
                                  style: AppTypography.caption,
                                ),
                              ],
                            ),
                          );
                        }
                        final order = orders[index];
                        return _OrderListCard(
                          order: order,
                          onTap: () =>
                              context.push(RoutePaths.orderDetails(order.id)),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderListCard extends StatelessWidget {
  const _OrderListCard({required this.order, required this.onTap});

  final Order order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final totalQty = order.items.fold<int>(0, (sum, i) => sum + i.quantity);
    final itemsPreview = order.items
        .take(2)
        .map((i) => '${i.quantity}× ${i.displayName}')
        .join(', ');
    final moreItems = order.items.length > 2 ? ' +${order.items.length - 2}' : '';
    final addressText = order.deliveryAddress.isNotEmpty &&
            order.deliveryAddress != 'Delivery address'
        ? order.deliveryAddress
        : order.locality;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(order.displayNumber, style: AppTypography.h3),
                  const Spacer(),
                  OrderStatusChip(status: order.status),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  const Icon(
                    Icons.person_outline_rounded,
                    size: 16,
                    color: AppColors.iconMuted,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      order.customerName,
                      style: AppTypography.bodyMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.location_on_outlined,
                      size: 16,
                      color: AppColors.iconMuted,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      addressText,
                      style: AppTypography.caption,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              if (order.items.isNotEmpty) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.shopping_bag_outlined,
                      size: 16,
                      color: AppColors.iconMuted,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '$totalQty item${totalQty == 1 ? '' : 's'} • $itemsPreview$moreItems',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpacing.xs),
              const Divider(height: AppSpacing.sm),
              Row(
                children: [
                  PaymentBadge(paymentType: order.paymentType),
                  const SizedBox(width: AppSpacing.xs),
                  if (order.totalAmount > 0)
                    Text(
                      AppFormatters.currency(order.totalAmount),
                      style: AppTypography.title,
                    ),
                  const Spacer(),
                  if (order.pickupDistanceKm > 0)
                    Text(
                      '${AppFormatters.distanceKm(order.pickupDistanceKm)}${order.pickupEtaMin > 0 ? ' • ${order.pickupEtaMin} min' : ''}',
                      style: AppTypography.caption,
                    )
                  else if (order.assignedAt != null)
                    Text(
                      'Assigned ${AppFormatters.time12h(order.assignedAt!)}',
                      style: AppTypography.caption,
                    ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.iconMuted,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
