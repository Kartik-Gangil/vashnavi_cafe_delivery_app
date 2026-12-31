import 'package:flutter/material.dart';
import 'package:rider_app/core/theme/app_tokens.dart';

/// Smooth pulsing shimmer container for skeleton placeholders (no external package).
class SkeletonShimmer extends StatefulWidget {
  const SkeletonShimmer({super.key, required this.child});

  final Widget child;

  @override
  State<SkeletonShimmer> createState() => _SkeletonShimmerState();
}

class _SkeletonShimmerState extends State<SkeletonShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final opacity = 0.45 + (_controller.value * 0.45);
        return Opacity(opacity: opacity, child: child);
      },
      child: widget.child,
    );
  }
}

class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = AppRadii.sm,
    this.color = AppColors.border,
  });

  final double? width;
  final double height;
  final double radius;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class SkeletonCircle extends StatelessWidget {
  const SkeletonCircle({
    super.key,
    required this.size,
    this.color = AppColors.border,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }
}

/// Compact animated 3-dot loader for buttons (replaces CircularProgressIndicator).
class InlineLoadingDots extends StatefulWidget {
  const InlineLoadingDots({
    super.key,
    this.color = AppColors.onPrimary,
    this.size = 6,
  });

  final Color color;
  final double size;

  @override
  State<InlineLoadingDots> createState() => _InlineLoadingDotsState();
}

class _InlineLoadingDotsState extends State<InlineLoadingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final active = (_controller.value * 3).floor() % 3;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final isActive = i == active;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: isActive ? widget.size + 2 : widget.size,
              height: isActive ? widget.size + 2 : widget.size,
              decoration: BoxDecoration(
                color: isActive
                    ? widget.color
                    : widget.color.withValues(alpha: 0.45),
                shape: BoxShape.circle,
              ),
            );
          }),
        );
      },
    );
  }
}

/// Skeleton list matching AssignedOrdersScreen and OrderHistoryScreen cards.
class OrderListSkeleton extends StatelessWidget {
  const OrderListSkeleton({super.key, this.itemCount = 4});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return SkeletonShimmer(
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (_, _) => const _OrderCardSkeleton(),
      ),
    );
  }
}

class _OrderCardSkeleton extends StatelessWidget {
  const _OrderCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: const [
                SkeletonBox(width: 96, height: 18),
                Spacer(),
                SkeletonBox(width: 84, height: 24, radius: AppRadii.pill),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            const SkeletonBox(width: 160, height: 14),
            const SizedBox(height: AppSpacing.xs),
            const SkeletonBox(width: double.infinity, height: 12),
            const SizedBox(height: 6),
            const SkeletonBox(width: 210, height: 12),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: const [
                SkeletonBox(width: 72, height: 14),
                Spacer(),
                SkeletonBox(width: 64, height: 20, radius: AppRadii.sm),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Skeleton matching OrderDetailsScreen and NavigateRestaurantScreen.
class OrderDetailSkeleton extends StatelessWidget {
  const OrderDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SkeletonShimmer(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        SkeletonBox(width: 64, height: 12),
                        SizedBox(height: 6),
                        SkeletonBox(width: 120, height: 24),
                        SizedBox(height: 6),
                        SkeletonBox(width: 140, height: 12),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: const [
                      SkeletonBox(width: 92, height: 24, radius: AppRadii.pill),
                      SizedBox(height: AppSpacing.xs),
                      SkeletonBox(width: 68, height: 22, radius: AppRadii.sm),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SkeletonCircle(size: 28),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        SkeletonBox(width: 80, height: 12),
                        SizedBox(height: 6),
                        SkeletonBox(width: 170, height: 16),
                        SizedBox(height: 6),
                        SkeletonBox(width: double.infinity, height: 12),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  SkeletonBox(width: 90, height: 12),
                  SizedBox(height: 8),
                  SkeletonBox(width: 150, height: 16),
                  SizedBox(height: AppSpacing.md),
                  SkeletonBox(width: 110, height: 12),
                  SizedBox(height: 6),
                  SkeletonBox(width: double.infinity, height: 14),
                  SizedBox(height: 6),
                  SkeletonBox(width: 220, height: 14),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  SkeletonBox(width: 120, height: 16),
                  SizedBox(height: AppSpacing.sm),
                  SkeletonBox(width: double.infinity, height: 14),
                  SizedBox(height: 8),
                  SkeletonBox(width: double.infinity, height: 14),
                  SizedBox(height: 12),
                  SkeletonBox(width: double.infinity, height: 18),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Skeleton matching DashboardScreen while profile/orders load.
class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SkeletonShimmer(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  const SkeletonCircle(size: 48),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        SkeletonBox(width: 140, height: 16),
                        SizedBox(height: 6),
                        SkeletonBox(width: 100, height: 12),
                      ],
                    ),
                  ),
                  const SkeletonBox(width: 80, height: 34, radius: AppRadii.pill),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: const [
              Expanded(
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonBox(width: 72, height: 12),
                        SizedBox(height: 8),
                        SkeletonBox(width: 60, height: 24),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonBox(width: 72, height: 12),
                        SizedBox(height: 8),
                        SkeletonBox(width: 84, height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          const _OrderCardSkeleton(),
          const SizedBox(height: AppSpacing.sm),
          const _OrderCardSkeleton(),
        ],
      ),
    );
  }
}

/// Skeleton matching ProfileScreen while rider profile loads.
class ProfileSkeleton extends StatelessWidget {
  const ProfileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SkeletonShimmer(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  const SkeletonCircle(size: 64),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        SkeletonBox(width: 150, height: 18),
                        SizedBox(height: 8),
                        SkeletonBox(width: 110, height: 13),
                        SizedBox(height: 8),
                        SkeletonBox(width: 78, height: 22, radius: AppRadii.pill),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          for (int i = 0; i < 4; i++) ...[
            const Card(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    SkeletonCircle(size: 28),
                    SizedBox(width: AppSpacing.md),
                    Expanded(child: SkeletonBox(height: 15)),
                    SizedBox(width: AppSpacing.md),
                    SkeletonBox(width: 16, height: 16),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
        ],
      ),
    );
  }
}
