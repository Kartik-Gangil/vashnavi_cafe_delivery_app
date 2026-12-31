import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rider_app/core/router/route_paths.dart';
import 'package:rider_app/core/services/maps_launcher.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/core/utils/formatters.dart';
import 'package:rider_app/core/utils/state_machine.dart';
import 'package:rider_app/core/widgets/bottom_action_bar.dart';
import 'package:rider_app/core/widgets/brand_illustrations.dart';
import 'package:rider_app/core/widgets/state_views.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';
import 'package:rider_app/data/models/delivery_api_models.dart';
import 'package:rider_app/data/models/rider.dart';
import 'package:rider_app/features/orders/widgets/quick_actions_row.dart';

// @req UI-MAP-01 @req FR-STACK-06 @req FR-STACK-07 @req DEC-18 Part 2 · 5 Navigate to Customer
class NavigateCustomerScreen extends ConsumerWidget {
  const NavigateCustomerScreen({super.key, this.orderId});

  final String? orderId;

  Future<void> _openMaps(
    BuildContext context,
    WidgetRef ref,
    String address,
  ) async {
    final pref = ref.read(riderStateProvider).preferredNavApp;
    final query = Uri.encodeComponent(address);
    final url = pref == PreferredNavApp.googleMaps
        ? 'https://www.google.com/maps/dir/?api=1&destination=$query'
        : 'geo:0,0?q=$query';
    final ok = await const UrlExternalLauncher().openUrl(url);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Destination: $address')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(riderStateProvider);
    final picked = state.pickedUpOrders;
    final current = (orderId != null
            ? picked.where((o) => o.id == orderId).firstOrNull
            : null) ??
        state.currentStop;

    if (current == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Go to Customer')),
        body: const EmptyStateView(
          icon: Icons.location_off_outlined,
          title: 'No picked-up order',
          subtitle: 'Pick up an order from the restaurant first.',
        ),
      );
    }

    final isStacked = picked.length == 2;
    final canSwap = OrderStateMachine.canSwapSequence(
      state.heldOrders.map((o) => o.status).toList(),
    );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        title: Column(
          children: [
            Text(
              'Go to Customer • ${current.displayNumber}',
              style: const TextStyle(
                color: AppColors.onPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '${current.customerName} • ${AppFormatters.distanceKm(current.dropDistanceKm)} away',
              style: const TextStyle(color: AppColors.onPrimary, fontSize: 12),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          if (isStacked)
            Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(AppRadii.md),
              ),
              child: Row(
                children: [
                  Text(
                    'Stop 1 of 2',
                    style: AppTypography.title.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: canSwap
                        ? () {
                            if (!state.isOnlineConnectivity) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Connect to the internet to continue.',
                                  ),
                                ),
                              );
                              return;
                            }
                            ref
                                .read(riderStateProvider.notifier)
                                .swapDeliverySequence();
                          }
                        : null,
                    icon: const Icon(Icons.swap_vert_rounded, size: 18),
                    label: const Text('Swap Stop'),
                  ),
                ],
              ),
            ),
          MapPreviewCard(
            destinationLabel: current.customerName,
            isCustomerLeg: true,
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              AppFormatters.distanceKm(current.dropDistanceKm),
                              style: AppTypography.h2,
                            ),
                            Text('Distance', style: AppTypography.caption),
                          ],
                        ),
                      ),
                      Container(width: 1, height: 36, color: AppColors.border),
                      Expanded(
                        child: Column(
                          children: [
                            Text('${current.dropEtaMin} min',
                                style: AppTypography.h2),
                            Text('Est. Time', style: AppTypography.caption),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: AppSpacing.lg),
                  Text('Drop Address', style: AppTypography.caption),
                  const SizedBox(height: 2),
                  Text(current.deliveryAddress, style: AppTypography.body),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (current.apiStatus == DeliveryStatus.pickedUp)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: OutlinedButton.icon(
                onPressed: () async {
                  final res = await ref
                      .read(riderStateProvider.notifier)
                      .markOutForDeliveryAsync(current.id);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        res.success
                            ? 'Marked Out for Delivery'
                            : (res.errorMessage ?? 'Unable to update status.'),
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.delivery_dining_rounded),
                label: const Text('Start Out for Delivery'),
              ),
            ),
          QuickActionsRow(order: current),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        primaryLabel: current.apiStatus == DeliveryStatus.outForDelivery ||
                current.reachedCustomerAt != null
            ? 'Enter Delivery OTP'
            : 'I Have Reached',
        onPrimary: () async {
          final res = await ref
              .read(riderStateProvider.notifier)
              .markReachedCustomerAsync(current.id);
          if (!context.mounted) return;
          if (res.success) {
            // @req DEC-18 "I Have Reached" at customer goes straight to OTP screen
            context.pushReplacement(RoutePaths.deliveryOtp(current.id));
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(res.errorMessage ?? 'Unable to update status.'),
              ),
            );
          }
        },
        secondaryLabel: 'Open in Maps',
        onSecondary: () => _openMaps(context, ref, current.deliveryAddress),
      ),
    );
  }
}
