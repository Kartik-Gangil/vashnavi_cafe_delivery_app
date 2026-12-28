import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rider_app/core/router/route_paths.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';
import 'package:rider_app/data/models/rider.dart';

// @req FR-SET-01 Screen N15: App Settings (no language selector)
class AppSettingsScreen extends ConsumerWidget {
  const AppSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(riderStateProvider);
    final config = ref.watch(appConfigProvider);
    final notifier = ref.read(riderStateProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('App Settings')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.xs,
                  ),
                  child: Text(
                    'Preferred Navigation App',
                    style: AppTypography.title,
                  ),
                ),
                RadioListTile<PreferredNavApp>(
                  value: PreferredNavApp.googleMaps,
                  groupValue: state.preferredNavApp,
                  title: const Text('Google Maps'),
                  onChanged: (v) {
                    if (v != null) notifier.setPreferredNavApp(v);
                  },
                ),
                const Divider(),
                RadioListTile<PreferredNavApp>(
                  value: PreferredNavApp.systemChooser,
                  groupValue: state.preferredNavApp,
                  title: const Text('System Maps Chooser'),
                  onChanged: (v) {
                    if (v != null) notifier.setPreferredNavApp(v);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.notifications_active_outlined),
                  title: const Text('Test Notification Sound'),
                  subtitle: const Text('Check assignment alert sound'),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Assignment alert sound tested.'),
                      ),
                    );
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.battery_charging_full_rounded),
                  title: const Text('Battery Optimization Guide'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(RoutePaths.batteryGuide),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: const Text('Terms & Conditions'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(RoutePaths.legalDoc('terms')),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Privacy Policy'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(RoutePaths.legalDoc('privacy')),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'App Version: ${config.appVersion}',
            style: AppTypography.caption,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
