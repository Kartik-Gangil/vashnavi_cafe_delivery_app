import 'package:flutter_riverpod/flutter_riverpod.dart';

// @req SRS-8.5 @req UI-GEN-08
class AppConfig {
  const AppConfig({
    this.appName = 'Vaishnavi Cafe Delivery Partner',
    this.appVersion = '1.0.0+1',
    this.minSupportedVersion = '1.0.0',
    this.apiBaseUrl = const String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'https://restro-pos-gamma.vercel.app',
    ),
    this.workerBaseUrl = const String.fromEnvironment(
      'WORKER_BASE_URL',
      defaultValue: '',
    ),
    this.useLiveApiOverride,
    this.restaurantName = 'Vaishnavi Cafe & Restaurant',
    this.restaurantAddress =
        'Shop No. 5, Vaishali Nagar, Jaipur, Rajasthan 302021',
    this.restaurantPhone = '+91 141 234 5678',
    this.supportPhone = '+91 98765 43210',
    this.supportWhatsapp = '+91 98765 43210',
    this.supportEmail = 'support@vaishnavicafe.com',
    this.supportHoursLabel = '09:00 AM - 11:00 PM IST',
    this.is24x7Support = false,
    this.isSupportOpenNow = true,
    this.termsVersion = 'v1.0',
    this.sosNumber = '112',
    this.baseFare = 20.0,
    this.perKmRate = 5.0,
    this.maxOrdersPerRider = 2,
    this.historyMaxRangeDays = 92,
    this.otpResendMax = 3,
    this.otpResendCooldownSec = 30,
    this.loginResendCooldownSec = 30,
    this.otpMaxAttempts = 5,
    this.notificationRetentionDays = 30,
    this.locationPingIntervalSec = 30,
  });

  final String appName;
  final String appVersion;
  final String minSupportedVersion;
  final String apiBaseUrl;
  final String workerBaseUrl;
  final bool? useLiveApiOverride;
  final String restaurantName;
  final String restaurantAddress;
  final String restaurantPhone;
  final String supportPhone;
  final String supportWhatsapp;
  final String supportEmail;
  final String supportHoursLabel;
  final bool is24x7Support;
  final bool isSupportOpenNow;
  final String termsVersion;
  final String sosNumber;
  final double baseFare;
  final double perKmRate;
  final int maxOrdersPerRider;
  final int historyMaxRangeDays;
  final int otpResendMax;
  final int otpResendCooldownSec;
  final int loginResendCooldownSec;
  final int otpMaxAttempts;
  final int notificationRetentionDays;
  final int locationPingIntervalSec;

  static const String placeholderBaseUrl = 'https://<your-vercel-domain>';

  /// Enables live REST calls whenever a real API_BASE_URL is configured
  /// or [useLiveApiOverride] is explicitly set to true.
  bool get isLiveApiEnabled {
    if (useLiveApiOverride != null) return useLiveApiOverride!;
    final trimmed = apiBaseUrl.trim();
    return trimmed.isNotEmpty && !trimmed.contains('<your-vercel-domain>');
  }

  /// Enables direct calls to `restro-delivery-worker` when WORKER_BASE_URL
  /// is configured to a real host.
  bool get isWorkerConfigured {
    final trimmed = workerBaseUrl.trim();
    return trimmed.isNotEmpty && !trimmed.contains('<your-render-worker>');
  }
}

/// Forces live REST API mode so session restore, OTP verification,
/// and order fetching always hit the real backend instead of mock data.
final appConfigProvider = Provider<AppConfig>((ref) => const AppConfig(
  useLiveApiOverride: true,
));
