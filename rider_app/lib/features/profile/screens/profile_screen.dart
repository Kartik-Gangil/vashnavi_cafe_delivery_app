import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rider_app/core/router/route_paths.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/core/widgets/brand_illustrations.dart';
import 'package:rider_app/core/widgets/skeleton_loader.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';

// @req UI-PROF-01 @req FR-PROF-01..03 @req DEC-11 @req FR-AUTH-09 @req FR-AUTH-10 Part 3 · 3 & 3 · 5 Profile & Logout
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _isInitialLoading = false;

  @override
  void initState() {
    super.initState();
    _isInitialLoading = ref.read(riderStateProvider).rider.id.isEmpty &&
        ref.read(appConfigProvider).isLiveApiEnabled;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      try {
        await ref.read(riderStateProvider.notifier).refreshProfileAsync();
      } finally {
        if (mounted && _isInitialLoading) {
          setState(() => _isInitialLoading = false);
        }
      }
    });
  }

  Future<void> _showLogoutSheet(BuildContext context, WidgetRef ref) async {
    final state = ref.read(riderStateProvider);
    if (state.heldOrders.any((o) => o.isNonTerminal)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Complete your active delivery before logging out'),
        ),
      );
      return;
    }

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  color: AppColors.dangerBg,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.logout_rounded,
                  color: AppColors.danger,
                  size: 28,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Log Out', style: AppTypography.h2),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Are you sure you want to log out from the app?',
                style: AppTypography.body.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.danger,
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Yes, Log Out'),
              ),
              const SizedBox(height: AppSpacing.xs),
              OutlinedButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed == true && context.mounted) {
      final ok = await ref.read(riderStateProvider.notifier).logoutAsync();
      if (ok && context.mounted) {
        context.go(RoutePaths.login);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(riderStateProvider);
    final rider = state.rider;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'App Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(RoutePaths.appSettings),
          ),
        ],
      ),
      body: (_isInitialLoading && rider.id.isEmpty)
          ? const ProfileSkeleton()
          : RefreshIndicator(
              onRefresh: () =>
                  ref.read(riderStateProvider.notifier).refreshProfileAsync(),
              child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          if (state.lastApiError != null && rider.id.isEmpty) ...[
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.warningBg,
                borderRadius: BorderRadius.circular(AppRadii.md),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: AppColors.warningText,
                    size: 18,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      state.lastApiError!,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.warningText,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => ref
                        .read(riderStateProvider.notifier)
                        .refreshProfileAsync(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(AppRadii.lg),
            ),
            child: Row(
              children: [
                const RiderAvatarPlaceholder(size: 62),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rider.name,
                        style: AppTypography.h2.copyWith(
                          color: AppColors.onPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        rider.mobileNumber,
                        style: AppTypography.body.copyWith(
                          color: AppColors.onPrimary.withValues(alpha: 0.9),
                        ),
                      ),
                      if (rider.isVerified) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.success,
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Verified Partner',
                                style: TextStyle(
                                  color: AppColors.onPrimary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              SizedBox(width: 4),
                              Icon(
                                Icons.verified_rounded,
                                size: 14,
                                color: AppColors.onPrimary,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Vehicle Information', style: AppTypography.caption),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      const Icon(
                        Icons.electric_moped_rounded,
                        size: 36,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rider.vehicleModel,
                              style: AppTypography.title,
                            ),
                            Text(
                              rider.vehicleRegNumber,
                              style: AppTypography.caption,
                            ),
                          ],
                        ),
                      ),
                      if (rider.isEv)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primarySoft,
                            borderRadius: BorderRadius.circular(AppRadii.sm),
                          ),
                          child: Text(
                            'EV',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          // @req FR-PROF-03 & DEC-11 Bank Details and Documents omitted
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.person_outline_rounded),
                  title: const Text('Personal Information'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(RoutePaths.personalInfo),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.account_balance_wallet_outlined),
                  title: const Text('Earnings Summary'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(RoutePaths.earningsSummary),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.headset_mic_outlined),
                  title: const Text('Help & Support'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(RoutePaths.helpSupport),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.settings_outlined),
                  title: const Text('App Settings'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(RoutePaths.appSettings),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            child: ListTile(
              leading: const Icon(Icons.logout_rounded, color: AppColors.danger),
              title: Text(
                'Log Out',
                style: AppTypography.title.copyWith(color: AppColors.danger),
              ),
              onTap: () => _showLogoutSheet(context, ref),
            ),
          ),
        ],
        ),
      ),
    );
  }
}
