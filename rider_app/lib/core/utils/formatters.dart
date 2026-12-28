import 'package:intl/intl.dart';

// @req UI-GEN-04 @req FR-HIST-03
class AppFormatters {
  const AppFormatters._();

  static const Duration _istOffset = Duration(hours: 5, minutes: 30);

  static DateTime toIst(DateTime dt) {
    final utc = dt.isUtc ? dt : dt.toUtc();
    return utc.add(_istOffset);
  }

  static String currency(double amount, {bool forceDecimals = false}) {
    final isWhole = (amount - amount.roundToDouble()).abs() < 0.005;
    final pattern = (forceDecimals || !isWhole) ? '₹#,##,##0.00' : '₹#,##,##0';
    return NumberFormat(pattern, 'en_IN').format(amount);
  }

  static String distanceKm(double km) {
    final rounded = ((km * 10) + 1e-9).round() / 10;
    return '${rounded.toStringAsFixed(1)} km';
  }

  static String date(DateTime dt) {
    final ist = toIst(dt);
    return DateFormat('dd MMM yyyy', 'en_US').format(ist);
  }

  static String time12h(DateTime dt) {
    final ist = toIst(dt);
    return DateFormat('hh:mm a', 'en_US').format(ist);
  }

  static String dateTime(DateTime dt) {
    return '${date(dt)} at ${time12h(dt)}';
  }

  static String groupDayLabel(DateTime dt, {DateTime? now}) {
    final istTarget = toIst(dt);
    final istNow = toIst(now ?? DateTime.now().toUtc());
    final targetDay = DateTime(istTarget.year, istTarget.month, istTarget.day);
    final today = DateTime(istNow.year, istNow.month, istNow.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final formatted = date(dt);
    if (targetDay == today) return 'Today, $formatted';
    if (targetDay == yesterday) return 'Yesterday, $formatted';
    return formatted;
  }

  static String firstName(String fullName) {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return '';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  static String maskMobileWithSpacing(String mobile) {
    final digits = mobile.replaceAll(RegExp(r'[^0-9]'), '');
    final ten = digits.length >= 10
        ? digits.substring(digits.length - 10)
        : digits;
    if (ten.length == 10) {
      return '+91 ${ten.substring(0, 5)} ${ten.substring(5)}';
    }
    return mobile;
  }
}
