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

enum HistoryStatusTab { all, delivered, cancelled }

enum HistoryRangeChip { today, week, month, custom }

// @req UI-HIST-01 @req FR-HIST-01 @req FR-HIST-02 @req FR-HIST-04 Part 3 · 1 Order History
class OrderHistoryScreen extends ConsumerStatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  ConsumerState<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends ConsumerState<OrderHistoryScreen> {
  HistoryStatusTab _tab = HistoryStatusTab.delivered;
  HistoryRangeChip _rangeChip = HistoryRangeChip.today;
  DateTimeRange? _customRange;
  bool _isInitialLoading = false;

  @override
  void initState() {
    super.initState();
    _isInitialLoading = ref.read(riderStateProvider).historyOrders.isEmpty &&
        ref.read(appConfigProvider).isLiveApiEnabled;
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

  DateTime _eventTime(Order o) =>
      o.deliveredAt ?? o.cancelledAt ?? o.failedAt ?? o.createdAt;

  bool _matchesTab(Order o) {
    switch (_tab) {
      case HistoryStatusTab.all:
        return true;
      case HistoryStatusTab.delivered:
        return o.status == OrderStatus.delivered;
      case HistoryStatusTab.cancelled:
        return o.status == OrderStatus.cancelled ||
            o.status == OrderStatus.failed;
    }
  }

  bool _matchesRange(Order o, DateTime nowUtc) {
    final dtIst = AppFormatters.toIst(_eventTime(o));
    final nowIst = AppFormatters.toIst(nowUtc);
    final day = DateTime(dtIst.year, dtIst.month, dtIst.day);
    final today = DateTime(nowIst.year, nowIst.month, nowIst.day);

    switch (_rangeChip) {
      case HistoryRangeChip.today:
        return day == today;
      case HistoryRangeChip.week:
        // @req A-12 Monday-Sunday in IST
        final monday = today.subtract(Duration(days: today.weekday - 1));
        final sunday = monday.add(const Duration(days: 6));
        return !day.isBefore(monday) && !day.isAfter(sunday);
      case HistoryRangeChip.month:
        return day.year == today.year && day.month == today.month;
      case HistoryRangeChip.custom:
        if (_customRange == null) return true;
        final start = DateTime(
          _customRange!.start.year,
          _customRange!.start.month,
          _customRange!.start.day,
        );
        final end = DateTime(
          _customRange!.end.year,
          _customRange!.end.month,
          _customRange!.end.day,
        );
        return !day.isBefore(start) && !day.isAfter(end);
    }
  }

  Future<void> _pickDateRange() async {
    final config = ref.read(appConfigProvider);
    final now = ref.read(appClockProvider).nowUtc();
    final earliest = now.subtract(Duration(days: config.historyMaxRangeDays));
    final picked = await showDateRangePicker(
      context: context,
      firstDate: earliest,
      lastDate: now,
      initialDateRange: _customRange,
    );
    if (picked != null && mounted) {
      setState(() {
        _customRange = picked;
        _rangeChip = HistoryRangeChip.custom;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(riderStateProvider);
    final config = ref.watch(appConfigProvider);
    final nowUtc = ref.watch(appClockProvider).nowUtc();

    final filtered = state.historyOrders
        .where((o) => _matchesTab(o) && _matchesRange(o, nowUtc))
        .toList()
      ..sort((a, b) => _eventTime(b).compareTo(_eventTime(a)));

    final totalEarnings =
        filtered.fold<double>(0, (sum, o) => sum + o.earnings.total);

    final Map<String, List<Order>> grouped = {};
    for (final order in filtered) {
      final label = AppFormatters.groupDayLabel(_eventTime(order), now: nowUtc);
      grouped.putIfAbsent(label, () => []).add(order);
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded),
          onPressed: () => Scaffold.maybeOf(context)?.openDrawer(),
        ),
        title: const Text('Order History'),
        actions: [
          IconButton(
            tooltip: 'Select date range',
            icon: const Icon(Icons.calendar_today_outlined),
            onPressed: _pickDateRange,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    _TabButton(
                      label: 'All Orders',
                      selected: _tab == HistoryStatusTab.all,
                      onTap: () => setState(() => _tab = HistoryStatusTab.all),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _TabButton(
                      label: 'Delivered',
                      selected: _tab == HistoryStatusTab.delivered,
                      onTap: () =>
                          setState(() => _tab = HistoryStatusTab.delivered),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _TabButton(
                      label: 'Cancelled',
                      selected: _tab == HistoryStatusTab.cancelled,
                      onTap: () =>
                          setState(() => _tab = HistoryStatusTab.cancelled),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('Today'),
                        selected: _rangeChip == HistoryRangeChip.today,
                        onSelected: (_) =>
                            setState(() => _rangeChip = HistoryRangeChip.today),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      ChoiceChip(
                        label: const Text('This Week'),
                        selected: _rangeChip == HistoryRangeChip.week,
                        onSelected: (_) =>
                            setState(() => _rangeChip = HistoryRangeChip.week),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      ChoiceChip(
                        label: const Text('This Month'),
                        selected: _rangeChip == HistoryRangeChip.month,
                        onSelected: (_) =>
                            setState(() => _rangeChip = HistoryRangeChip.month),
                      ),
                      if (_customRange != null) ...[
                        const SizedBox(width: AppSpacing.xs),
                        ChoiceChip(
                          label: Text(
                            '${AppFormatters.date(_customRange!.start)} - ${AppFormatters.date(_customRange!.end)}',
                          ),
                          selected: _rangeChip == HistoryRangeChip.custom,
                          onSelected: (_) => setState(
                            () => _rangeChip = HistoryRangeChip.custom,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${filtered.length} orders',
                      style: AppTypography.caption,
                    ),
                    Text(
                      'Earned: ${AppFormatters.currency(totalEarnings)}',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: (_isInitialLoading && filtered.isEmpty)
                ? const OrderListSkeleton()
                : filtered.isEmpty
                ? const EmptyStateView(
                    icon: Icons.history_rounded,
                    title: 'No orders found',
                    subtitle: 'Try changing the status tab or date range.',
                  )
                : ListView(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    children: [
                      for (final entry in grouped.entries) ...[
                        Padding(
                          padding: const EdgeInsets.only(
                            top: AppSpacing.xs,
                            bottom: AppSpacing.xs,
                          ),
                          child: Text(entry.key, style: AppTypography.caption),
                        ),
                        for (final order in entry.value)
                          _HistoryCard(
                            order: order,
                            restaurantName: config.restaurantName,
                            eventTime: _eventTime(order),
                            onTap: () => context.push(
                              RoutePaths.historyDetail(order.id),
                            ),
                          ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.md),
        child: Container(
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
          child: Text(
            label,
            style: AppTypography.caption.copyWith(
              color: selected ? AppColors.onPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.order,
    required this.restaurantName,
    required this.eventTime,
    required this.onTap,
  });

  final Order order;
  final String restaurantName;
  final DateTime eventTime;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final earned = order.earnings.total;
    final showEarnings =
        order.status == OrderStatus.delivered || earned > 0;

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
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
                  Text(order.displayNumber, style: AppTypography.title),
                  const Spacer(),
                  OrderStatusChip(status: order.status),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                AppFormatters.time12h(eventTime),
                style: AppTypography.caption,
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(restaurantName, style: AppTypography.bodyMedium),
                        Text(order.locality, style: AppTypography.caption),
                      ],
                    ),
                  ),
                  Text(
                    showEarnings ? AppFormatters.currency(earned) : '—',
                    style: AppTypography.title,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Text(
                    '${AppFormatters.distanceKm(order.dropDistanceKm)} • ${order.deliveryDurationMin} min',
                    style: AppTypography.caption,
                  ),
                  const Spacer(),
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
