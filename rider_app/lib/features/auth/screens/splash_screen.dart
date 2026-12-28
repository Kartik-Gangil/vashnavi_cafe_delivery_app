import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rider_app/core/router/app_router.dart';
import 'package:rider_app/core/router/route_paths.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/core/widgets/brand_illustrations.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';

// @req UI-SPLASH-01 Part 1 · 1.1 Splash Screen (3 dots = animated loader, not carousel)
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key, this.autoRedirect = true});

  final bool autoRedirect;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _dotsController;
  Timer? _navTimer;

  @override
  void initState() {
    super.initState();
    _dotsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();

    if (widget.autoRedirect) {
      _bootstrap();
    }
  }

  Future<void> _bootstrap() async {
    final notifier = ref.read(riderStateProvider.notifier);
    await Future.wait([
      notifier.restoreSession(),
      Future<void>.delayed(const Duration(milliseconds: 1200)),
    ]);
    if (!mounted) return;
    final state = ref.read(riderStateProvider);
    if (state.forceUpdateRequired) {
      context.go(RoutePaths.forceUpdate);
    } else if (state.accountInactive) {
      context.go(RoutePaths.accountInactive);
    } else if (state.isAuthenticated) {
      context.go(homeOrOnboardingRoute(state));
    } else {
      context.go(RoutePaths.login);
    }
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _dotsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(appConfigProvider);
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const BrandScooterIllustration(size: 108),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  config.appName,
                  style: AppTypography.h1,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Delivering happiness to our customers',
                  style: AppTypography.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xxl),
                AnimatedBuilder(
                  animation: _dotsController,
                  builder: (context, _) {
                    final activeIndex =
                        (_dotsController.value * 3).floor() % 3;
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(3, (i) {
                        final isActive = i == activeIndex;
                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: isActive ? 10 : 8,
                          height: isActive ? 10 : 8,
                          decoration: BoxDecoration(
                            color: isActive
                                ? AppColors.primary
                                : AppColors.border,
                            shape: BoxShape.circle,
                          ),
                        );
                      }),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
