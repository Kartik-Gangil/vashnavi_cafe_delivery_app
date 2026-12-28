import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/core/widgets/bottom_action_bar.dart';
import 'package:rider_app/core/services/location_tracker.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';
import 'package:rider_app/data/models/rider.dart';

// @req UI-PERM-01 @req NFR-COMP-03 @req LEG-01 Screen N1: Location Permission Disclosure
class LocationDisclosureScreen extends ConsumerStatefulWidget {
  const LocationDisclosureScreen({super.key});

  @override
  ConsumerState<LocationDisclosureScreen> createState() =>
      _LocationDisclosureScreenState();
}

class _LocationDisclosureScreenState
    extends ConsumerState<LocationDisclosureScreen> {
  bool _isSubmitting = false;

  Future<void> _handleAllowLocation() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    try {
      final notifier = ref.read(riderStateProvider.notifier);
      final result = await notifier.setLocationPermission(
        LocationPermissionLevel.alwaysGranted,
      );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);

      switch (result) {
        case LocationPermissionResult.granted:
        case LocationPermissionResult.whileInUseGranted:
          final res = await notifier.tryGoOnlineAsync();
          if (!mounted) return;
          if (res.success) {
            if (result == LocationPermissionResult.whileInUseGranted) {
              messenger.showSnackBar(
                const SnackBar(
                  content: Text(
                    'You are online! For background tracking, enable "Allow all the time" in App Settings.',
                  ),
                ),
              );
            }
            if (context.canPop()) context.pop();
          } else {
            messenger.showSnackBar(
              SnackBar(
                content: Text(
                  res.errorMessage ?? 'Unable to go online. Please try again.',
                ),
              ),
            );
          }
        case LocationPermissionResult.denied:
          messenger.showSnackBar(
            const SnackBar(
              content: Text(
                'Location permission denied. Enable location access to go Online.',
              ),
            ),
          );
        case LocationPermissionResult.permanentlyDenied:
          messenger.showSnackBar(
            SnackBar(
              content: const Text(
                'Location permission permanently denied. Please enable it in App Settings.',
              ),
              action: SnackBarAction(
                label: 'Settings',
                onPressed: () => notifier.openLocationSettings(),
              ),
            ),
          );
        case LocationPermissionResult.servicesDisabled:
          messenger.showSnackBar(
            SnackBar(
              content: const Text(
                'Location services (GPS) are turned off. Please enable GPS in device settings.',
              ),
              action: SnackBarAction(
                label: 'Settings',
                onPressed: () => notifier.openLocationSettings(),
              ),
            ),
          );
        case LocationPermissionResult.unknown:
          messenger.showSnackBar(
            SnackBar(
              content: const Text(
                'Unable to check location permission. Please allow location in App Settings and try again.',
              ),
              action: SnackBarAction(
                label: 'Settings',
                onPressed: () => notifier.openLocationSettings(),
              ),
            ),
          );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifier = ref.read(riderStateProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Location Permission')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 88,
                height: 88,
                decoration: const BoxDecoration(
                  color: AppColors.primarySoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.location_on_rounded,
                  size: 46,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Use your location to receive & deliver orders',
              style: AppTypography.h2,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Vaishnavi Cafe Delivery Partner collects location data even when the app is closed or in the background, strictly while your status is Online:',
              style: AppTypography.body,
            ),
            const SizedBox(height: AppSpacing.md),
            const _BulletItem(
              text: 'Assign nearby orders based on your current distance to the restaurant.',
            ),
            const _BulletItem(
              text: 'Share live delivery progress with the restaurant and customer after pickup.',
            ),
            const _BulletItem(
              text: 'Support SOS safety alerts if you request emergency assistance.',
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'No location is collected when you are Offline.',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        primaryLabel: _isSubmitting ? 'Going Online...' : 'Allow Always Location',
        onPrimary: _isSubmitting ? null : _handleAllowLocation,
        secondaryLabel: 'Not Now',
        onSecondary: _isSubmitting
            ? null
            : () {
                notifier.setLocationPermission(LocationPermissionLevel.denied);
                if (context.canPop()) context.pop();
              },
      ),
    );
  }
}

class _BulletItem extends StatelessWidget {
  const _BulletItem({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Icon(Icons.circle, size: 7, color: AppColors.primary),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(child: Text(text, style: AppTypography.body)),
        ],
      ),
    );
  }
}
