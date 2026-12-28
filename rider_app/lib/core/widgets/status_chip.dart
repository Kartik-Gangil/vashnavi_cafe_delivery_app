import 'package:flutter/material.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/data/models/order.dart';
import 'package:rider_app/data/models/rider.dart';

// @req UI-GEN-06 @req UI-GEN-07 @req NFR-ACC-02
class OrderStatusChip extends StatelessWidget {
  const OrderStatusChip({super.key, required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final token = AppStatusTokens.forStatus(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: token.background,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: token.border),
      ),
      child: Text(
        token.label,
        style: AppTypography.caption.copyWith(
          color: token.foreground,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class WorkStatusPill extends StatelessWidget {
  const WorkStatusPill({
    super.key,
    required this.workStatus,
    this.onTap,
  });

  final WorkStatus workStatus;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isOnline = workStatus == WorkStatus.online;
    final bg = isOnline ? AppColors.successBg : AppColors.surfaceMuted;
    final fg = isOnline ? AppColors.successText : AppColors.textSecondary;
    final dot = isOnline ? AppColors.success : AppColors.iconMuted;
    final label = isOnline ? 'Online' : 'Offline';

    return Semantics(
      button: onTap != null,
      label: 'Work status: $label',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40, minWidth: 96),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(AppRadii.pill),
              border: Border.all(
                color: isOnline
                    ? AppColors.success.withValues(alpha: 0.35)
                    : AppColors.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: AppTypography.bodyMedium.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PaymentBadge extends StatelessWidget {
  const PaymentBadge({super.key, required this.paymentType});

  final PaymentType paymentType;

  @override
  Widget build(BuildContext context) {
    final isCod = paymentType == PaymentType.cod;
    final bg = isCod ? AppColors.warningBg : AppColors.successBg;
    final fg = isCod ? AppColors.warningText : AppColors.successText;
    final label = isCod ? 'COD' : 'Prepaid';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.sm),
      ),
      child: Text(
        label,
        style: AppTypography.caption.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
