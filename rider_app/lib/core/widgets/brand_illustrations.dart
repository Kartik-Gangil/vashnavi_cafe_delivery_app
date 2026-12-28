import 'package:flutter/material.dart';
import 'package:rider_app/core/theme/app_tokens.dart';

// @req AGENTS-6 Placeholder vector graphics until designer exports PNG/SVG assets
class BrandScooterIllustration extends StatelessWidget {
  const BrandScooterIllustration({
    super.key,
    this.size = 96,
    this.withCircleBg = true,
  });

  final double size;
  final bool withCircleBg;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(
      Icons.delivery_dining_rounded,
      size: size * 0.54,
      color: AppColors.primary,
    );
    if (!withCircleBg) return icon;
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: AppColors.primarySoft,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: icon,
    );
  }
}

class RiderAvatarPlaceholder extends StatelessWidget {
  const RiderAvatarPlaceholder({super.key, this.size = 56});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.onPrimary.withValues(alpha: 0.16),
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.onPrimary.withValues(alpha: 0.4),
          width: 2,
        ),
      ),
      child: Icon(
        Icons.person_rounded,
        size: size * 0.56,
        color: AppColors.onPrimary,
      ),
    );
  }
}

class StorefrontPlaceholderIllustration extends StatelessWidget {
  const StorefrontPlaceholderIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 140,
      height: 112,
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppRadii.xl),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Icon(
            Icons.storefront_rounded,
            size: 64,
            color: AppColors.primary,
          ),
          Positioned(
            right: 18,
            bottom: 16,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.location_on,
                size: 16,
                color: AppColors.onPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PickupBagIllustration extends StatelessWidget {
  const PickupBagIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 120,
      height: 110,
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppRadii.xl),
      ),
      child: const Icon(
        Icons.shopping_bag_rounded,
        size: 60,
        color: AppColors.primary,
      ),
    );
  }
}

class OtpShieldIllustration extends StatelessWidget {
  const OtpShieldIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 96,
      decoration: const BoxDecoration(
        color: AppColors.primarySoft,
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.verified_user_rounded,
        size: 50,
        color: AppColors.primary,
      ),
    );
  }
}

// @req API-MAPS-03 @req UI-MAP-01 Route preview fallback canvas matching Part 2 screens 2 & 5
class MapPreviewCard extends StatelessWidget {
  const MapPreviewCard({
    super.key,
    required this.destinationLabel,
    required this.isCustomerLeg,
    this.height = 240,
  });

  final String destinationLabel;
  final bool isCustomerLeg;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFEEF2F7),
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: CustomPaint(
          painter: _RouteMapPainter(isCustomerLeg: isCustomerLeg),
          child: Stack(
            children: [
              Positioned(
                left: 12,
                top: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    destinationLabel,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 12,
                bottom: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.my_location_rounded,
                        size: 14,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Route preview',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RouteMapPainter extends CustomPainter {
  const _RouteMapPainter({required this.isCustomerLeg});

  final bool isCustomerLeg;

  @override
  void paint(Canvas canvas, Size size) {
    final roadPaint = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..strokeWidth = 6
      ..style = PaintingStyle.stroke;

    for (var i = 1; i <= 3; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y - 16), roadPaint);
    }
    for (var i = 1; i <= 3; i++) {
      final x = size.width * i / 4;
      canvas.drawLine(Offset(x, 0), Offset(x + 18, size.height), roadPaint);
    }

    final start = Offset(size.width * 0.28, size.height * 0.78);
    final mid1 = Offset(size.width * 0.42, size.height * 0.52);
    final mid2 = Offset(size.width * 0.56, size.height * 0.44);
    final end = Offset(size.width * 0.70, size.height * 0.22);

    final routePaint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..lineTo(mid1.dx, mid1.dy)
      ..lineTo(mid2.dx, mid2.dy)
      ..lineTo(end.dx, end.dy);
    canvas.drawPath(path, routePaint);

    // Rider marker
    canvas.drawCircle(
      start,
      11,
      Paint()..color = AppColors.primary,
    );
    canvas.drawCircle(
      start,
      5,
      Paint()..color = AppColors.onPrimary,
    );

    // Destination pin
    canvas.drawCircle(
      end,
      11,
      Paint()
        ..color = isCustomerLeg ? AppColors.warning : AppColors.primaryDark,
    );
    canvas.drawCircle(
      end,
      4.5,
      Paint()..color = AppColors.onPrimary,
    );
  }

  @override
  bool shouldRepaint(covariant _RouteMapPainter oldDelegate) =>
      oldDelegate.isCustomerLeg != isCustomerLeg;
}
