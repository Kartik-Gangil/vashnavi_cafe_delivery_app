import 'package:flutter_test/flutter_test.dart';
import 'package:rider_app/core/utils/formatters.dart';

void main() {
  group('AppFormatters', () {
    test('@req UI-GEN-04 formats INR currency without unnecessary decimals and with decimals', () {
      expect(AppFormatters.currency(40), '₹40');
      expect(AppFormatters.currency(1280), '₹1,280');
      expect(AppFormatters.currency(40.5, forceDecimals: true), '₹40.50');
      expect(AppFormatters.currency(200, forceDecimals: true), '₹200.00');
    });

    test('@req UI-GEN-04 formats distance in km with 1 decimal place', () {
      expect(AppFormatters.distanceKm(2.4), '2.4 km');
      expect(AppFormatters.distanceKm(3), '3.0 km');
      expect(AppFormatters.distanceKm(0.85), '0.9 km');
    });

    test('@req UI-GEN-04 formats dates as DD MMM YYYY and 12-hour IST time', () {
      // 2024-05-31 06:15:00Z == 2024-05-31 11:45:00 IST
      final utc = DateTime.utc(2024, 5, 31, 6, 15);
      expect(AppFormatters.date(utc), '31 May 2024');
      expect(AppFormatters.time12h(utc), '11:45 AM');
      expect(AppFormatters.dateTime(utc), '31 May 2024 at 11:45 AM');
    });

    test('@req FR-HIST-03 extracts customer first name only', () {
      expect(AppFormatters.firstName('Rahul Sharma'), 'Rahul');
      expect(AppFormatters.firstName('  Neha   Gupta '), 'Neha');
      expect(AppFormatters.firstName('Asha'), 'Asha');
    });
  });
}
