import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rider_app/core/constants/order_constants.dart';
import 'package:rider_app/core/router/route_paths.dart';
import 'package:rider_app/core/services/maps_launcher.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/core/utils/state_machine.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';
import 'package:rider_app/data/models/order.dart';

// @req FR-CALL-01..03 @req FR-RCANCEL-01..04 @req FR-SOS-01 Part 2 Quick Actions & N9 Cancel Form
class QuickActionsRow extends ConsumerWidget {
  const QuickActionsRow({super.key, required this.order});

  final Order order;

  Future<void> _callCustomer(BuildContext context, WidgetRef ref) async {
    final state = ref.read(riderStateProvider);
    if (!state.isOnlineConnectivity) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Connect to the internet to continue.')),
      );
      return;
    }
    final phone = ref
        .read(riderStateProvider.notifier)
        .fetchCustomerPhoneForCall(order.id);
    if (phone == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Customer contact not available.')),
      );
      return;
    }
    await const UrlExternalLauncher().openUrl('tel:$phone');
  }

  Future<void> _callRestaurant(BuildContext context, WidgetRef ref) async {
    final phone = order.restaurantPhone ?? ref.read(appConfigProvider).restaurantPhone;
    await const UrlExternalLauncher().openUrl('tel:$phone');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canCall = OrderStateMachine.canCallCustomer(order.status);
    final canCancel = OrderStateMachine.canRequestCancel(order.status);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (order.hasPendingCancelRequest)
          Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.warningBg,
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.hourglass_top_rounded,
                  color: AppColors.warningText,
                  size: 18,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    'Cancel request sent. Waiting for admin.',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.warningText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    final ok = ref
                        .read(riderStateProvider.notifier)
                        .withdrawCancelRequest(order.id);
                    if (!ok && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Connect to the internet to continue.'),
                        ),
                      );
                    }
                  },
                  child: const Text('Withdraw'),
                ),
              ],
            ),
          ),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            if (canCall)
              _QuickActionTile(
                icon: Icons.phone_rounded,
                color: AppColors.success,
                label: 'Call Customer',
                onTap: () => _callCustomer(context, ref),
              ),
            _QuickActionTile(
              icon: Icons.store_mall_directory_rounded,
              color: AppColors.primary,
              label: 'Call Restaurant',
              onTap: () => _callRestaurant(context, ref),
            ),
            _QuickActionTile(
              icon: Icons.chat_rounded,
              color: AppColors.primary,
              label: 'Chat Support',
              onTap: () => context.push(RoutePaths.supportChat),
            ),
            if (canCancel && !order.hasPendingCancelRequest)
              _QuickActionTile(
                icon: Icons.cancel_rounded,
                color: AppColors.danger,
                label: 'Cancel Delivery',
                onTap: () => showCancelDeliveryModal(context, ref, order),
              ),
          ],
        ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 82),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: 4),
              Text(
                label,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// @req FR-RCANCEL-01..03 Screen N9: Cancel Delivery Request Form
Future<void> showCancelDeliveryModal(
  BuildContext context,
  WidgetRef ref,
  Order order,
) async {
  CancelReasonCode selectedReason = CancelReasonCode.vehicleBreakdown;
  final noteController = TextEditingController();
  String? errorText;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) => Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          MediaQuery.of(ctx).viewInsets.bottom + AppSpacing.md,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Request Cancel Delivery', style: AppTypography.h3),
              const SizedBox(height: 4),
              Text(
                'Order ${order.displayNumber} • Admin will review and decide the outcome.',
                style: AppTypography.caption,
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final reason in CancelReasonCode.values)
                RadioListTile<CancelReasonCode>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: reason,
                  groupValue: selectedReason,
                  title: Text(reason.label, style: AppTypography.bodyMedium),
                  onChanged: (val) {
                    if (val != null) {
                      setModalState(() {
                        selectedReason = val;
                        errorText = null;
                      });
                    }
                  },
                ),
              if (selectedReason == CancelReasonCode.other) ...[
                const SizedBox(height: AppSpacing.xs),
                TextField(
                  controller: noteController,
                  maxLength: OrderConstants.cancelNoteMaxLength,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Describe the reason',
                    errorText: errorText,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.danger,
                ),
                onPressed: () async {
                  if (!ref.read(riderStateProvider).isOnlineConnectivity) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Connect to the internet to continue.'),
                      ),
                    );
                    return;
                  }
                  if (selectedReason == CancelReasonCode.other &&
                      noteController.text.trim().isEmpty) {
                    setModalState(
                      () => errorText = 'Please enter a short reason.',
                    );
                    return;
                  }
                  final res = await ref
                      .read(riderStateProvider.notifier)
                      .submitCancelRequestAsync(
                        order.id,
                        reason: selectedReason,
                        note: noteController.text,
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (!res.success && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          res.errorMessage ?? 'Unable to update delivery.',
                        ),
                      ),
                    );
                  }
                },
                child: const Text('Submit Cancel Request'),
              ),
              const SizedBox(height: AppSpacing.xs),
              OutlinedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Keep Delivering'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  noteController.dispose();
}
