import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rider_app/core/router/route_paths.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/core/utils/formatters.dart';
import 'package:rider_app/core/widgets/skeleton_loader.dart';
import 'package:rider_app/core/widgets/state_views.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';
import 'package:rider_app/data/models/notification_item.dart';

// @req FR-NOTIF-01 @req NFR-NOTIF-01 Screen N11: Notification Centre
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _isInitialLoading = false;

  @override
  void initState() {
    super.initState();
    _isInitialLoading = ref.read(riderStateProvider).notifications.isEmpty &&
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

  IconData _iconFor(NotificationType type) {
    switch (type) {
      case NotificationType.assignment:
        return Icons.assignment_turned_in_outlined;
      case NotificationType.cancelled:
        return Icons.cancel_outlined;
      case NotificationType.unassigned:
        return Icons.swap_horiz_rounded;
      case NotificationType.supportReply:
        return Icons.chat_bubble_outline_rounded;
      case NotificationType.cancelRequestDecision:
        return Icons.gavel_rounded;
    }
  }

  Color _colorFor(NotificationType type) {
    switch (type) {
      case NotificationType.assignment:
      case NotificationType.supportReply:
        return AppColors.primary;
      case NotificationType.cancelled:
        return AppColors.danger;
      case NotificationType.unassigned:
        return AppColors.warning;
      case NotificationType.cancelRequestDecision:
        return AppColors.textSecondary;
    }
  }

  Color _bgFor(NotificationType type) {
    switch (type) {
      case NotificationType.assignment:
      case NotificationType.supportReply:
        return AppColors.primarySoft;
      case NotificationType.cancelled:
        return AppColors.dangerBg;
      case NotificationType.unassigned:
        return AppColors.warningBg;
      case NotificationType.cancelRequestDecision:
        return AppColors.surfaceMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(riderStateProvider);
    final notifier = ref.read(riderStateProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (state.unreadNotificationsCount > 0)
            TextButton(
              onPressed: notifier.markAllNotificationsRead,
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => notifier.refreshOrdersAsync(),
        child: (_isInitialLoading && state.notifications.isEmpty)
            ? const OrderListSkeleton(itemCount: 4)
            : state.notifications.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      SizedBox(height: AppSpacing.xxl),
                      EmptyStateView(
                        icon: Icons.notifications_none_rounded,
                        title: 'No notifications yet',
                        subtitle:
                            'Order assignments, cancellations, and updates will appear here.',
                      ),
                    ],
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: state.notifications.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.xs),
                    itemBuilder: (context, index) {
                      final item = state.notifications[index];
                      final accent = _colorFor(item.type);
                      final badgeBg = _bgFor(item.type);
                      return Dismissible(
                        key: ValueKey(item.id),
                        direction: DismissDirection.endToStart,
                        onDismissed: (_) =>
                            notifier.dismissNotification(item.id),
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: AppSpacing.lg),
                          decoration: BoxDecoration(
                            color: AppColors.dangerBg,
                            borderRadius: BorderRadius.circular(AppRadii.lg),
                          ),
                          child: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.danger,
                          ),
                        ),
                        child: Card(
                          color: item.isRead
                              ? AppColors.surface
                              : AppColors.primarySoft.withValues(alpha: 0.5),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: badgeBg,
                              child: Icon(
                                _iconFor(item.type),
                                color: accent,
                              ),
                            ),
                            title: Text(
                              item.title,
                              style: AppTypography.bodyMedium.copyWith(
                                fontWeight: item.isRead
                                    ? FontWeight.w500
                                    : FontWeight.w700,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 2),
                                Text(item.body, style: AppTypography.caption),
                                const SizedBox(height: 4),
                                Text(
                                  AppFormatters.dateTime(item.createdAt),
                                  style: AppTypography.caption,
                                ),
                              ],
                            ),
                            trailing: item.isRead
                                ? null
                                : Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: accent,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                            onTap: () {
                              notifier.markNotificationRead(item.id);
                              if (item.type == NotificationType.supportReply) {
                                context.push(RoutePaths.supportChat);
                              } else if (item.orderId != null) {
                                final order =
                                    notifier.findOrderById(item.orderId!);
                                if (order != null && order.isNonTerminal) {
                                  context
                                      .push(RoutePaths.orderDetails(order.id));
                                } else if (order != null) {
                                  context.push(
                                      RoutePaths.historyDetail(order.id));
                                } else {
                                  context.push(
                                      RoutePaths.orderDetails(item.orderId!));
                                }
                              }
                            },
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
