import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rider_app/core/router/app_router.dart';
import 'package:rider_app/core/theme/app_theme.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/core/widgets/brand_illustrations.dart';
import 'package:rider_app/core/widgets/skeleton_loader.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';
import 'package:rider_app/l10n/app_localizations.dart';

// @req UI-GEN-02 @req UI-GEN-05 @req UI-GEN-08
class RiderPartnerApp extends ConsumerWidget {
  const RiderPartnerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final config = ref.watch(appConfigProvider);

    return MaterialApp.router(
      title: config.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: router,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en')],
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        final clampedScaler = mq.textScaler.clamp(
          minScaleFactor: 1.0,
          maxScaleFactor: 1.3,
        );
        return MediaQuery(
          data: mq.copyWith(textScaler: clampedScaler),
          child: child ??
              const Scaffold(
                backgroundColor: AppColors.surface,
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      BrandScooterIllustration(size: 88),
                      SizedBox(height: AppSpacing.lg),
                      SkeletonShimmer(
                        child: SkeletonBox(
                          width: 140,
                          height: 12,
                          radius: AppRadii.pill,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        );
      },
    );
  }
}
