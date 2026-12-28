import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/data/models/order.dart';

double _contrastRatio(Color a, Color b) {
  double lum(Color c) {
    final channels = [c.r, c.g, c.b].map((v) {
      return v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    }).toList();
    return 0.2126 * channels[0] + 0.7152 * channels[1] + 0.0722 * channels[2];
  }

  final l1 = lum(a);
  final l2 = lum(b);
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('AppTokens', () {
    test('@req UI-GEN-08 uses primary brand color #1E3A8A and accessible contrast', () {
      expect(AppColors.primary, const Color(0xFF1E3A8A));
      expect(_contrastRatio(AppColors.primary, AppColors.onPrimary), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(AppColors.textPrimary, AppColors.surface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(AppColors.textSecondary, AppColors.surface), greaterThanOrEqualTo(4.5));
    });

    test('@req UI-GEN-06 @req UI-GEN-07 @req NFR-ACC-02 @tc TC-49 defines all statuses with labels and >= 4.5:1 contrast', () {
      for (final status in OrderStatus.values) {
        final token = AppStatusTokens.forStatus(status);
        expect(token.label.trim(), isNotEmpty);
        expect(
          _contrastRatio(token.foreground, token.background),
          greaterThanOrEqualTo(4.5),
          reason: 'Status ${status.name} failed WCAG AA contrast',
        );
      }
    });
  });
}
