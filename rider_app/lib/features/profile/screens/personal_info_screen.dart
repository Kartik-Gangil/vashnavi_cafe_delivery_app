import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';

// @req FR-PROF-01 @req FR-PROF-03 @req UI-PROF-01 Screen N14: Read-only Personal Information
class PersonalInfoScreen extends ConsumerWidget {
  const PersonalInfoScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rider = ref.watch(riderStateProvider).rider;

    return Scaffold(
      appBar: AppBar(title: const Text('Personal Information')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            child: Text(
              'Profile details are managed by the restaurant admin and are read-only.',
              style: AppTypography.caption.copyWith(color: AppColors.primary),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            child: Column(
              children: [
                ListTile(
                  title: const Text('Full Name'),
                  subtitle: Text(rider.name),
                ),
                const Divider(),
                ListTile(
                  title: const Text('Mobile Number'),
                  subtitle: Text(rider.mobileNumber),
                ),
                const Divider(),
                ListTile(
                  title: const Text('Vehicle Type'),
                  subtitle: Text(
                    rider.isEv ? '${rider.vehicleType} (EV)' : rider.vehicleType,
                  ),
                ),
                const Divider(),
                ListTile(
                  title: const Text('Vehicle Model'),
                  subtitle: Text(rider.vehicleModel),
                ),
                const Divider(),
                ListTile(
                  title: const Text('Registration Number'),
                  subtitle: Text(rider.vehicleRegNumber),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
