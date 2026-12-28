import 'package:flutter/material.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/data/mock/mock_seed_data.dart';

// @req FR-HELP-03 Screen N16: FAQ List
class FaqScreen extends StatelessWidget {
  const FaqScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('FAQs')),
      body: ListView.separated(
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: MockSeedData.faqs.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
        itemBuilder: (context, index) {
          final item = MockSeedData.faqs[index];
          return Card(
            child: ExpansionTile(
              title: Text(item.question, style: AppTypography.bodyMedium),
              childrenPadding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.md,
              ),
              children: [
                Text(
                  item.answer,
                  style: AppTypography.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
