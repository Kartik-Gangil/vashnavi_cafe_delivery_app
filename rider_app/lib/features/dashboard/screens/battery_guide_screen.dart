import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rider_app/core/router/route_paths.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/core/widgets/bottom_action_bar.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';

// @req UI-BATT-01 @req R-04 Screen N7: Android Battery-Optimization Guide
class BatteryGuideScreen extends ConsumerWidget {
  const BatteryGuideScreen({super.key});

  void _dismiss(BuildContext context, WidgetRef ref) {
    ref.read(riderStateProvider.notifier).dismissBatteryGuide();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(RoutePaths.home);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Battery Optimization')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 84,
                height: 84,
                decoration: const BoxDecoration(
                  color: AppColors.primarySoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.battery_charging_full_rounded,
                  size: 44,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Keep delivery tracking reliable',
              style: AppTypography.h2,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Some Android devices pause background tracking to save battery. To avoid missed order alerts or location gaps during active deliveries, set battery usage to Unrestricted.',
              style: AppTypography.body,
            ),
            const SizedBox(height: AppSpacing.lg),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '1. Open Device Battery Settings',
                      style: AppTypography.bodyMedium,
                    ),
                    SizedBox(height: AppSpacing.xs),
                    Text(
                      '2. Find Vaishnavi Cafe Delivery Partner',
                      style: AppTypography.bodyMedium,
                    ),
                    SizedBox(height: AppSpacing.xs),
                    Text(
                      '3. Select "Unrestricted" or "Don\'t optimize"',
                      style: AppTypography.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        primaryLabel: 'Open Battery Settings',
        onPrimary: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please disable battery optimization in device settings.'),
            ),
          );
          _dismiss(context, ref);
        },
        secondaryLabel: 'Continue',
        onSecondary: () => _dismiss(context, ref),
      ),
    );
  }
}
