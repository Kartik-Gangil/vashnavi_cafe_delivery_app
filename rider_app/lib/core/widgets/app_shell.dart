import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rider_app/core/router/route_paths.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/core/widgets/brand_illustrations.dart';
import 'package:rider_app/core/widgets/state_views.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';

// @req UI-DASH-02 @req FR-DASH-09 @req UI-NOTICE-01 Bottom nav visible on all main screens
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(riderStateProvider);
    final config = ref.watch(appConfigProvider);
    final notifier = ref.read(riderStateProvider.notifier);

    return Scaffold(
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.lg),
                color: AppColors.primary,
                child: Row(
                  children: [
                    const RiderAvatarPlaceholder(size: 52),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.rider.name,
                            style: AppTypography.title.copyWith(
                              color: AppColors.onPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            state.rider.mobileNumber,
                            style: AppTypography.caption.copyWith(
                              color: AppColors.onPrimary.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.person_outline_rounded),
                      title: const Text('Profile'),
                      onTap: () {
                        Navigator.pop(context);
                        navigationShell.goBranch(3);
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.account_balance_wallet_outlined),
                      title: const Text('Earnings Summary'),
                      onTap: () {
                        Navigator.pop(context);
                        context.push(RoutePaths.earningsSummary);
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.headset_mic_outlined),
                      title: const Text('Help & Support'),
                      onTap: () {
                        Navigator.pop(context);
                        context.push(RoutePaths.helpSupport);
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.description_outlined),
                      title: const Text('Terms & Conditions'),
                      onTap: () {
                        Navigator.pop(context);
                        context.push(RoutePaths.legalDoc('terms'));
                      },
                    ),
                    const Divider(),
                    SwitchListTile(
                      secondary: Icon(
                        state.isOnlineConnectivity
                            ? Icons.wifi_rounded
                            : Icons.wifi_off_rounded,
                      ),
                      title: const Text('Simulate Connectivity'),
                      subtitle: Text(
                        state.isOnlineConnectivity ? 'Connected' : 'Offline mode',
                      ),
                      value: state.isOnlineConnectivity,
                      onChanged: notifier.setConnectivity,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text(
                  '${config.appName}\nVersion ${config.appVersion}',
                  style: AppTypography.caption,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          if (!state.isOnlineConnectivity)
            SafeArea(
              bottom: false,
              child: OfflineStateBanner(pendingCount: state.pendingSyncCount),
            ),
          if (state.activeNotice != null)
            MaterialBanner(
              backgroundColor: AppColors.warningBg,
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    state.activeNotice!.title,
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.warningText,
                    ),
                  ),
                  Text(
                    state.activeNotice!.message,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.warningText,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: notifier.clearNotice,
                  child: const Text('Dismiss'),
                ),
              ],
            ),
          Expanded(child: navigationShell),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: navigationShell.currentIndex,
        onTap: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Badge(
              isLabelVisible: state.assignedOrders.isNotEmpty,
              label: Text('${state.assignedOrders.length}'),
              child: const Icon(Icons.assignment_outlined),
            ),
            activeIcon: Badge(
              isLabelVisible: state.assignedOrders.isNotEmpty,
              label: Text('${state.assignedOrders.length}'),
              child: const Icon(Icons.assignment_rounded),
            ),
            label: 'Orders',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.history_rounded),
            activeIcon: Icon(Icons.history_rounded),
            label: 'History',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            activeIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
