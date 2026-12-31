import 'package:flutter/material.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/core/content/app_static_content.dart';

// @req FR-AUTH-01 @req LEG-02 Screen N18: Terms & Conditions / Privacy Policy Viewer
class LegalDocScreen extends StatelessWidget {
  const LegalDocScreen({super.key, required this.docType});

  final String docType;

  @override
  Widget build(BuildContext context) {
    final isPrivacy = docType == 'privacy';
    final title = isPrivacy ? 'Privacy Policy' : 'Terms & Conditions';
    final body = isPrivacy
        ? AppStaticContent.privacyPolicyText
        : AppStaticContent.termsAndConditionsText;

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Text(body, style: AppTypography.body),
          ),
        ),
      ),
    );
  }
}
