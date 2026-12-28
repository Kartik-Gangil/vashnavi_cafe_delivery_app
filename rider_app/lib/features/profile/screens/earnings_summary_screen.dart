import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/core/utils/formatters.dart';
import 'package:rider_app/core/widgets/state_views.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';
import 'package:rider_app/data/models/order.dart';

enum EarningsRange { today, week, month }

// @req FR-EARN-07 @req DEC-20 Screen N13: Earnings Summary
class EarningsSummaryScreen extends ConsumerStatefulWidget {
  const EarningsSummaryScreen({super.key});

  @override
  ConsumerState<EarningsSummaryScreen> createState() =>
      _EarningsSummaryScreenState();
}

class _EarningsSummaryScreenState extends ConsumerState<EarningsSummaryScreen> {
  EarningsRange _range = EarningsRange.today;

  DateTime _eventTime(Order o) =>
      o.deliveredAt ?? o.cancelledAt ?? o.failedAt ?? o.createdAt;

  bool _inRange(Order o, DateTime nowUtc) {
    final dtIst = AppFormatters.toIst(_eventTime(o));
    final nowIst = AppFormatters.toIst(nowUtc);
    final day = DateTime(dtIst.year, dtIst.month, dtIst.day);
    final today = DateTime(nowIst.year, nowIst.month, nowIst.day);
    switch (_range) {
      case EarningsRange.today:
        return day == today;
      case EarningsRange.week:
        final monday = today.subtract(Duration(days: today.weekday - 1));
        final sunday = monday.add(const Duration(days: 6));
        return !day.isBefore(monday) && !day.isAfter(sunday);
      case EarningsRange.month:
        return day.year == today.year && day.month == today.month;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(riderStateProvider);
    final nowUtc = ref.watch(appClockProvider).nowUtc();
    final orders = state.historyOrders
        .where((o) => _inRange(o, nowUtc) && o.earnings.total > 0)
        .toList();

    final deliveredCount =
        orders.where((o) => o.status == OrderStatus.delivered).length;
    final totalEarned =
        orders.fold<double>(0, (sum, o) => sum + o.earnings.total);

    final Map<String, List<Order>> perDay = {};
    for (final order in orders) {
      final label = AppFormatters.date(_eventTime(order));
      perDay.putIfAbsent(label, () => []).add(order);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Earnings Summary')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Row(
            children: [
              ChoiceChip(
                label: const Text('Today'),
                selected: _range == EarningsRange.today,
                onSelected: (_) =>
                    setState(() => _range = EarningsRange.today),
              ),
              const SizedBox(width: AppSpacing.xs),
              ChoiceChip(
                label: const Text('This Week'),
                selected: _range == EarningsRange.week,
                onSelected: (_) => setState(() => _range = EarningsRange.week),
              ),
              const SizedBox(width: AppSpacing.xs),
              ChoiceChip(
                label: const Text('This Month'),
                selected: _range == EarningsRange.month,
                onSelected: (_) =>
                    setState(() => _range = EarningsRange.month),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(AppRadii.lg),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total Earned',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.onPrimary.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppFormatters.currency(totalEarned),
                  style: AppTypography.h1.copyWith(color: AppColors.onPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  '$deliveredCount deliveries',
                  style: AppTypography.body.copyWith(
                    color: AppColors.onPrimary.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Daily Breakdown', style: AppTypography.title),
          const SizedBox(height: AppSpacing.xs),
          if (perDay.isEmpty)
            const EmptyStateView(
              icon: Icons.account_balance_wallet_outlined,
              title: 'No earnings in this period',
              subtitle: 'Completed deliveries will show here.',
            )
          else
            for (final entry in perDay.entries)
              Card(
                margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: ListTile(
                  title: Text(entry.key, style: AppTypography.bodyMedium),
                  subtitle: Text('${entry.value.length} order(s)'),
                  trailing: Text(
                    AppFormatters.currency(
                      entry.value.fold<double>(
                        0,
                        (sum, o) => sum + o.earnings.total,
                      ),
                    ),
                    style: AppTypography.title.copyWith(
                      color: AppColors.successText,
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
