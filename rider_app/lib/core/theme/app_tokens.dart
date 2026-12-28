import 'package:flutter/material.dart';
import 'package:rider_app/data/models/order.dart';

// @req UI-GEN-06 @req UI-GEN-07 @req UI-GEN-08 @req NFR-ACC-02
class AppColors {
  const AppColors._();

  static const Color primary = Color(0xFF1E3A8A);
  static const Color primaryDark = Color(0xFF172554);
  static const Color primarySoft = Color(0xFFEFF6FF);
  static const Color onPrimary = Color(0xFFFFFFFF);

  static const Color surface = Color(0xFFFFFFFF);
  static const Color background = Color(0xFFF8FAFC);
  static const Color surfaceMuted = Color(0xFFF1F5F9);
  static const Color border = Color(0xFFE2E8F0);

  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF475569);
  static const Color iconMuted = Color(0xFF64748B);

  static const Color success = Color(0xFF16A34A);
  static const Color successBg = Color(0xFFDCFCE7);
  static const Color successText = Color(0xFF166534);

  static const Color warning = Color(0xFFD97706);
  static const Color warningBg = Color(0xFFFEF3C7);
  static const Color warningText = Color(0xFF92400E);

  static const Color danger = Color(0xFFDC2626);
  static const Color dangerBg = Color(0xFFFEE2E2);
  static const Color dangerText = Color(0xFF991B1B);
}

class StatusToken {
  const StatusToken({
    required this.label,
    required this.background,
    required this.foreground,
    required this.border,
  });

  final String label;
  final Color background;
  final Color foreground;
  final Color border;
}

class AppStatusTokens {
  const AppStatusTokens._();

  static const Map<OrderStatus, StatusToken> _tokens = {
    OrderStatus.newOrder: StatusToken(
      label: 'New',
      background: Color(0xFFEFF6FF),
      foreground: Color(0xFF1E40AF),
      border: Color(0xFFBFDBFE),
    ),
    OrderStatus.pendingAssignment: StatusToken(
      label: 'Queued',
      background: Color(0xFFFEF3C7),
      foreground: Color(0xFF92400E),
      border: Color(0xFFFDE68A),
    ),
    OrderStatus.assigned: StatusToken(
      label: 'New',
      background: Color(0xFFEFF6FF),
      foreground: Color(0xFF1D4ED8),
      border: Color(0xFFBFDBFE),
    ),
    OrderStatus.accepted: StatusToken(
      label: 'Accepted',
      background: Color(0xFFFEF3C7),
      foreground: Color(0xFFB45309),
      border: Color(0xFFFDE68A),
    ),
    OrderStatus.reachedRestaurant: StatusToken(
      label: 'At Restaurant',
      background: Color(0xFFFFEDD5),
      foreground: Color(0xFF9A3412),
      border: Color(0xFFFED7AA),
    ),
    OrderStatus.pickedUp: StatusToken(
      label: 'Out for Delivery',
      background: Color(0xFFDBEAFE),
      foreground: Color(0xFF1E40AF),
      border: Color(0xFF93C5FD),
    ),
    OrderStatus.reachedCustomer: StatusToken(
      label: 'At Customer',
      background: Color(0xFFE0E7FF),
      foreground: Color(0xFF3730A3),
      border: Color(0xFFC7D2FE),
    ),
    OrderStatus.delivered: StatusToken(
      label: 'Delivered',
      background: Color(0xFFDCFCE7),
      foreground: Color(0xFF166534),
      border: Color(0xFF86EFAC),
    ),
    OrderStatus.cancelled: StatusToken(
      label: 'Cancelled',
      background: Color(0xFFFEE2E2),
      foreground: Color(0xFF991B1B),
      border: Color(0xFFFECACA),
    ),
    OrderStatus.failed: StatusToken(
      label: 'Failed',
      background: Color(0xFFF1F5F9),
      foreground: Color(0xFF334155),
      border: Color(0xFFCBD5E1),
    ),
  };

  static StatusToken forStatus(OrderStatus status) => _tokens[status]!;
}

class AppSpacing {
  const AppSpacing._();

  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double minTapTarget = 48;
}

class AppRadii {
  const AppRadii._();

  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double pill = 999;
}

class AppTypography {
  const AppTypography._();

  static const TextStyle h1 = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    height: 1.25,
  );

  static const TextStyle h2 = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    height: 1.3,
  );

  static const TextStyle h3 = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    height: 1.3,
  );

  static const TextStyle title = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    height: 1.35,
  );

  static const TextStyle body = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
    height: 1.45,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
    height: 1.4,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
    height: 1.35,
  );

  static const TextStyle button = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );
}
