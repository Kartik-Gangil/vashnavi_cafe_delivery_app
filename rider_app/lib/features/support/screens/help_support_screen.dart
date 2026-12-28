import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rider_app/core/router/route_paths.dart';
import 'package:rider_app/core/services/maps_launcher.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/core/widgets/safety_footer.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';

// @req FR-HELP-01 @req FR-HELP-02 @req DEC-13 @req FR-SOS-01 @req FR-SOS-02 Part 3 · 4 Help & Support (+ N17 SOS)
class HelpSupportScreen extends ConsumerWidget {
  const HelpSupportScreen({super.key});

  Future<void> _showSosDialog(BuildContext context, WidgetRef ref) async {
    final state = ref.read(riderStateProvider);
    final config = ref.read(appConfigProvider);

    if (!state.isOnlineConnectivity) {
      // @req FR-SOS-02 Offline SOS shows Call 112 now
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('SOS Emergency'),
          content: Text(
            'You are offline. Call ${config.sosNumber} now for emergency assistance.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: () {
                Navigator.pop(ctx);
                const UrlExternalLauncher().openUrl('tel:${config.sosNumber}');
              },
              child: Text('Call ${config.sosNumber} now'),
            ),
          ],
        ),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Trigger SOS Alert?'),
        content: Text(
          'This will send a high-priority SOS alert with your location to Admin and let you call ${config.sosNumber}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Send SOS Alert'),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'SOS alert sent to Admin. Dial ${config.sosNumber} if you need immediate help.',
          ),
          action: SnackBarAction(
            label: 'Call ${config.sosNumber}',
            onPressed: () {
              const UrlExternalLauncher().openUrl('tel:${config.sosNumber}');
            },
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Help & Support')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(AppRadii.lg),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.onPrimary.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.headset_mic_rounded,
                    color: AppColors.onPrimary,
                    size: 28,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "We're here to help!",
                        style: AppTypography.h2.copyWith(
                          color: AppColors.onPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Get quick support for your issues',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.onPrimary.withValues(alpha: 0.9),
                        ),
                      ),
                      const SizedBox(height: 4),
                      // @req DEC-13 & FR-HELP-02 "24x7" shown ONLY when configured
                      Text(
                        config.is24x7Support
                            ? '24x7 Customer Support'
                            : 'Support hours: ${config.supportHoursLabel}',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.onPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Quick Help', style: AppTypography.title),
          const SizedBox(height: AppSpacing.xs),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.quiz_outlined,
                      color: AppColors.primary),
                  title: const Text('FAQs'),
                  subtitle: const Text('Find answers to common questions'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(RoutePaths.faqs),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.chat_bubble_outline_rounded,
                      color: AppColors.primary),
                  title: const Text('Contact Support'),
                  subtitle: const Text('Chat or talk with our team'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(RoutePaths.supportChat),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.phone_outlined,
                      color: AppColors.primary),
                  title: const Text('Call Support'),
                  subtitle: Text(config.supportPhone),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => const UrlExternalLauncher()
                      .openUrl('tel:${config.supportPhone}'),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.chat_outlined,
                      color: AppColors.success),
                  title: const Text('WhatsApp Support'),
                  subtitle: const Text('Chat with us on WhatsApp'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    final digits = config.supportWhatsapp
                        .replaceAll(RegExp(r'[^0-9]'), '');
                    const UrlExternalLauncher()
                        .openUrl('https://wa.me/$digits');
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.email_outlined,
                      color: AppColors.primary),
                  title: const Text('Email Support'),
                  subtitle: Text(config.supportEmail),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => const UrlExternalLauncher()
                      .openUrl('mailto:${config.supportEmail}'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Safety & Other', style: AppTypography.title),
          const SizedBox(height: AppSpacing.xs),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.emergency_share_rounded,
                      color: AppColors.danger),
                  title: Text(
                    'SOS Emergency',
                    style: AppTypography.title.copyWith(color: AppColors.danger),
                  ),
                  subtitle: Text(
                    'Alert Admin & call ${config.sosNumber}',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _showSosDialog(context, ref),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: const Text('Terms & Conditions'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(RoutePaths.legalDoc('terms')),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SafetyFooter(supportPhone: config.supportPhone),
        ],
      ),
    );
  }
}
