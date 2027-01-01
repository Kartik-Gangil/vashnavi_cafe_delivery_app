import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rider_app/core/config/app_config.dart';
import 'package:rider_app/core/network/delivery_api_exception.dart';
import 'package:rider_app/core/network/delivery_worker_client.dart';
import 'package:rider_app/core/services/location_tracker.dart';
import 'package:rider_app/core/services/location_tracker_service.dart';
import 'package:rider_app/core/services/phone_auth_service.dart';
import 'package:rider_app/core/utils/clock.dart';
import 'package:rider_app/core/utils/state_machine.dart';
import 'package:rider_app/data/models/delivery_api_models.dart';
import 'package:rider_app/data/models/notification_item.dart';
import 'package:rider_app/data/models/order.dart';
import 'package:rider_app/data/models/rider.dart';
import 'package:rider_app/data/models/support_message.dart';
import 'package:rider_app/data/repositories/delivery_repository.dart';
import 'package:uuid/uuid.dart';

export 'package:rider_app/core/config/app_config.dart' show appConfigProvider;

enum MobileCheckResult { ok, notRegistered, inactive }

class ApiActionResult {
  const ApiActionResult({
    required this.success,
    this.errorCode,
    this.errorMessage,
    this.statusCode,
  });

  final bool success;
  final String? errorCode;
  final String? errorMessage;
  final int? statusCode;
}

class OtpVerifyResult {
  const OtpVerifyResult({
    required this.success,
    this.errorCode,
    this.errorMessage,
    this.attemptsLeft,
    this.locked = false,
  });

  final bool success;
  final String? errorCode;
  final String? errorMessage;
  final int? attemptsLeft;
  final bool locked;
}

class RiderNotice {
  const RiderNotice({
    required this.title,
    required this.message,
    this.payoutReview = false,
  });

  final String title;
  final String message;
  final bool payoutReview;
}

class RiderAppState {
  const RiderAppState({
    required this.isAuthenticated,
    required this.pendingMobileDigits,
    required this.acceptedTermsVersion,
    required this.accountInactive,
    required this.forceUpdateRequired,
    required this.rider,
    required this.workStatus,
    required this.locationPermission,
    required this.batteryGuideDismissed,
    required this.isOnlineConnectivity,
    required this.pendingSyncCount,
    required this.preferredNavApp,
    required this.heldOrders,
    required this.historyOrders,
    required this.notifications,
    required this.messages,
    this.isBusy = false,
    this.lastApiError,
    this.activeNotice,
    this.lastCompletedOrderId,
  });

  final bool isAuthenticated;
  final String pendingMobileDigits;
  final String acceptedTermsVersion;
  final bool accountInactive;
  final bool forceUpdateRequired;
  final RiderProfile rider;
  final WorkStatus workStatus;
  final LocationPermissionLevel locationPermission;
  final bool batteryGuideDismissed;
  final bool isOnlineConnectivity;
  final int pendingSyncCount;
  final PreferredNavApp preferredNavApp;
  final List<Order> heldOrders;
  final List<Order> historyOrders;
  final List<NotificationItem> notifications;
  final List<SupportMessage> messages;
  final bool isBusy;
  final String? lastApiError;
  final RiderNotice? activeNotice;
  final String? lastCompletedOrderId;

  List<Order> get assignedOrders =>
      heldOrders.where((o) => o.status == OrderStatus.assigned).toList();

  List<Order> get acceptedOrders =>
      heldOrders.where((o) => o.status == OrderStatus.accepted).toList();

  List<Order> get activeAcceptedOrders => heldOrders
      .where((o) => o.status != OrderStatus.assigned && o.isNonTerminal)
      .toList();

  bool get hasLocationPermissionForOnline =>
      locationPermission == LocationPermissionLevel.alwaysGranted ||
      locationPermission == LocationPermissionLevel.whileInUseOnly;

  List<Order> get pickedUpOrders {
    final list = heldOrders
        .where(
          (o) =>
              o.status == OrderStatus.pickedUp ||
              o.status == OrderStatus.reachedCustomer,
        )
        .toList();
    list.sort((a, b) => (a.deliverySeq ?? 99).compareTo(b.deliverySeq ?? 99));
    return list;
  }

  // @req SRS-1.5 Current stop = delivery_seq == 1 among picked up/reachedCustomer
  Order? get currentStop {
    final picked = pickedUpOrders;
    if (picked.isEmpty) return null;
    return picked.first;
  }

  // @req SRS-1.5 Current order = currentStop else active accepted/lowest-slot non-terminal order
  Order? get currentOrder {
    if (currentStop != null) return currentStop;
    if (heldOrders.isEmpty) return null;
    int stagePriority(OrderStatus status) {
      switch (status) {
        case OrderStatus.reachedCustomer:
          return 0;
        case OrderStatus.pickedUp:
          return 1;
        case OrderStatus.reachedRestaurant:
          return 2;
        case OrderStatus.accepted:
          return 3;
        case OrderStatus.assigned:
          return 4;
        default:
          return 5;
      }
    }

    final sorted = List<Order>.from(heldOrders)
      ..sort((a, b) {
        final pCmp = stagePriority(a.status).compareTo(stagePriority(b.status));
        if (pCmp != 0) return pCmp;
        return (a.riderSlot ?? 99).compareTo(b.riderSlot ?? 99);
      });
    return sorted.first;
  }

  int get unreadNotificationsCount =>
      notifications.where((n) => !n.isRead).length;

  int get completedTodayCount => completedTodayCountAt(DateTime.now().toUtc());

  int completedTodayCountAt(DateTime nowUtc) => historyOrders
      .where(
        (o) =>
            o.status == OrderStatus.delivered &&
            _isTodayIst(o.deliveredAt, nowUtc),
      )
      .length;

  double get earningsToday => earningsTodayAt(DateTime.now().toUtc());

  double earningsTodayAt(DateTime nowUtc) => historyOrders
      .where(
        (o) =>
            (o.status == OrderStatus.delivered ||
                o.status == OrderStatus.cancelled ||
                o.status == OrderStatus.failed) &&
            _isTodayIst(o.deliveredAt ?? o.cancelledAt ?? o.failedAt, nowUtc),
      )
      .fold(0.0, (sum, o) => sum + o.earnings.total);

  bool _isTodayIst(DateTime? dt, DateTime nowUtc) {
    if (dt == null) return false;
    final ist = dt.toUtc().add(const Duration(hours: 5, minutes: 30));
    final nowIst = nowUtc.toUtc().add(const Duration(hours: 5, minutes: 30));
    return ist.year == nowIst.year &&
        ist.month == nowIst.month &&
        ist.day == nowIst.day;
  }

  RiderAppState copyWith({
    bool? isAuthenticated,
    String? pendingMobileDigits,
    String? acceptedTermsVersion,
    bool? accountInactive,
    bool? forceUpdateRequired,
    RiderProfile? rider,
    WorkStatus? workStatus,
    LocationPermissionLevel? locationPermission,
    bool? batteryGuideDismissed,
    bool? isOnlineConnectivity,
    int? pendingSyncCount,
    PreferredNavApp? preferredNavApp,
    List<Order>? heldOrders,
    List<Order>? historyOrders,
    List<NotificationItem>? notifications,
    List<SupportMessage>? messages,
    bool? isBusy,
    String? lastApiError,
    bool clearLastApiError = false,
    RiderNotice? activeNotice,
    bool clearActiveNotice = false,
    String? lastCompletedOrderId,
  }) {
    return RiderAppState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      pendingMobileDigits: pendingMobileDigits ?? this.pendingMobileDigits,
      acceptedTermsVersion: acceptedTermsVersion ?? this.acceptedTermsVersion,
      accountInactive: accountInactive ?? this.accountInactive,
      forceUpdateRequired: forceUpdateRequired ?? this.forceUpdateRequired,
      rider: rider ?? this.rider,
      workStatus: workStatus ?? this.workStatus,
      locationPermission: locationPermission ?? this.locationPermission,
      batteryGuideDismissed:
          batteryGuideDismissed ?? this.batteryGuideDismissed,
      isOnlineConnectivity: isOnlineConnectivity ?? this.isOnlineConnectivity,
      pendingSyncCount: pendingSyncCount ?? this.pendingSyncCount,
      preferredNavApp: preferredNavApp ?? this.preferredNavApp,
      heldOrders: heldOrders ?? this.heldOrders,
      historyOrders: historyOrders ?? this.historyOrders,
      notifications: notifications ?? this.notifications,
      messages: messages ?? this.messages,
      isBusy: isBusy ?? this.isBusy,
      lastApiError:
          clearLastApiError ? null : (lastApiError ?? this.lastApiError),
      activeNotice:
          clearActiveNotice ? null : (activeNotice ?? this.activeNotice),
      lastCompletedOrderId: lastCompletedOrderId ?? this.lastCompletedOrderId,
    );
  }
}

class RiderStateNotifier extends StateNotifier<RiderAppState> {
  RiderStateNotifier({
    required this.config,
    required this.clock,
    this.repository,
    this.phoneAuthService,
    this.locationProvider,
    this.locationPermissionService,
    this.workerClient,
    this.locationTracker,
  }) : super(
          RiderAppState(
            isAuthenticated: false,
            pendingMobileDigits: '',
            acceptedTermsVersion: config.termsVersion,
            accountInactive: false,
            forceUpdateRequired: false,
            rider: const RiderProfile(
              id: '',
              name: 'Delivery Partner',
              mobileNumber: '',
              vehicleType: 'Vehicle',
              vehicleModel: 'Delivery Vehicle',
              vehicleRegNumber: '—',
              isEv: false,
              isVerified: false,
              accountStatus: AccountStatus.active,
              partnerStatus: DeliveryPartnerStatus.offline,
              isActive: true,
            ),
            workStatus: WorkStatus.offline,
            locationPermission: LocationPermissionLevel.notAsked,
            batteryGuideDismissed: false,
            isOnlineConnectivity: true,
            pendingSyncCount: 0,
            preferredNavApp: PreferredNavApp.googleMaps,
            heldOrders: const [],
            historyOrders: const [],
            notifications: const [],
            messages: const [],
          ),
        );

  final AppConfig config;
  final AppClock clock;
  final DeliveryRepository? repository;
  final PhoneAuthService? phoneAuthService;
  final LocationProvider? locationProvider;
  final LocationPermissionService? locationPermissionService;
  final DeliveryWorkerClient? workerClient;
  final LocationTrackerService? locationTracker;
  final _uuid = const Uuid();
  Timer? _locationTimer;
  bool _hasLoadedOrdersOnce = false;

  bool get _useLiveApi => config.isLiveApiEnabled && repository != null;

  @override
  void dispose() {
    _locationTimer?.cancel();
    locationTracker?.stop();
    super.dispose();
  }

  void _syncWorkerLocationTracker() {
    final tracker = locationTracker;
    if (tracker == null) return;
    if (!state.isAuthenticated || !tracker.workerClient.isConfigured) {
      tracker.stop();
      return;
    }
    final active = state.currentOrder;
    final isEmitEligible = active != null &&
        active.isNonTerminal &&
        (active.apiStatus == DeliveryStatus.assigned ||
            active.apiStatus == DeliveryStatus.accepted ||
            active.apiStatus == DeliveryStatus.pickedUp ||
            active.apiStatus == DeliveryStatus.outForDelivery);
    if (isEmitEligible) {
      tracker.start(active.id);
    } else {
      tracker.stop();
    }
  }

  void _startLocationPingLoop() {
    _locationTimer?.cancel();
    if (!_useLiveApi) return;
    _locationTimer = Timer.periodic(
      Duration(seconds: config.locationPingIntervalSec),
      (_) => sendCurrentLocationPing(),
    );
  }

  void _stopLocationPingLoop() {
    _locationTimer?.cancel();
    _locationTimer = null;
  }

  void _handleApiError(DeliveryApiException e) {
    if (e.isUnauthorized) {
      _stopLocationPingLoop();
      locationTracker?.stop();
      state = state.copyWith(
        isAuthenticated: false,
        workStatus: WorkStatus.offline,
        lastApiError: e.displayMessage,
      );
      return;
    }
    if (e.isForbidden) {
      _stopLocationPingLoop();
      locationTracker?.stop();
      state = state.copyWith(
        accountInactive: true,
        workStatus: WorkStatus.offline,
        lastApiError: e.displayMessage,
      );
      return;
    }
    state = state.copyWith(lastApiError: e.displayMessage);
  }

  /// Restores persisted FlutterSecureStorage session on SplashScreen via
  /// GET /api/delivery/profile and GET /api/delivery/orders.
  Future<void> restoreSession() async {
    if (!_useLiveApi) return;
    final token = await repository!.getStoredAccessToken();
    if (token == null || token.isEmpty) {
      state = state.copyWith(isAuthenticated: false);
      return;
    }
    // A stored access token means the rider is authenticated.
    // Try to fetch the profile, but keep the session alive even if the
    // profile call fails (transient network error, server temporarily down).
    try {
      final profile = await repository!.fetchProfile();
      final inactive = !profile.isActive ||
          profile.partnerStatus == DeliveryPartnerStatus.suspended;
      if (inactive) {
        state = state.copyWith(
          isAuthenticated: false,
          accountInactive: true,
          rider: profile,
          workStatus: WorkStatus.offline,
        );
        return;
      }
      final workStatus = profile.derivedWorkStatus;
      state = state.copyWith(
        isAuthenticated: true,
        accountInactive: false,
        rider: profile,
        workStatus: workStatus,
        clearLastApiError: true,
      );
      await syncLocationPermissionAsync();
      await refreshOrdersAsync();
      await registerPushTokenAsync();
      if (workStatus == WorkStatus.online &&
          state.hasLocationPermissionForOnline) {
        _startLocationPingLoop();
      }
    } on DeliveryApiException catch (e) {
      if (e.isUnauthorized) {
        _handleApiError(e);
      } else {
        // Profile fetch failed but token is valid — keep session authenticated.
        state = state.copyWith(
          isAuthenticated: true,
          clearLastApiError: true,
        );
      }
    } catch (_) {
      // Token is valid but profile fetch failed due to network — keep session authenticated.
      state = state.copyWith(
        isAuthenticated: true,
        clearLastApiError: true,
      );
    }
  }

  // @req FR-AUTH-02 @req FR-AUTH-08
  MobileCheckResult checkMobileNumber(String tenDigits) {
    if (tenDigits == '9999900000') {
      return MobileCheckResult.notRegistered;
    }
    if (tenDigits == '9999900009') {
      state = state.copyWith(accountInactive: true);
      return MobileCheckResult.inactive;
    }
    state = state.copyWith(
      pendingMobileDigits: tenDigits,
      accountInactive: false,
    );
    return MobileCheckResult.ok;
  }

  Future<ApiActionResult> sendLoginOtpAsync(String tenDigits) async {
    if (!state.isOnlineConnectivity) {
      return const ApiActionResult(
        success: false,
        errorCode: 'OFFLINE',
        errorMessage: 'Connect to the internet to continue.',
      );
    }
    if (!_useLiveApi) {
      final mockCheck = checkMobileNumber(tenDigits);
      switch (mockCheck) {
        case MobileCheckResult.notRegistered:
          return const ApiActionResult(
            success: false,
            errorCode: 'NOT_FOUND',
            errorMessage:
                'This number is not registered. Contact the restaurant admin.',
          );
        case MobileCheckResult.inactive:
          return const ApiActionResult(
            success: false,
            errorCode: 'ACCOUNT_INACTIVE',
            errorMessage: 'Your account is inactive. Contact the restaurant admin.',
            statusCode: 403,
          );
        case MobileCheckResult.ok:
          return const ApiActionResult(success: true);
      }
    }

    state = state.copyWith(
      pendingMobileDigits: tenDigits,
      accountInactive: false,
      isBusy: true,
      clearLastApiError: true,
    );
    try {
      await phoneAuthService?.sendOtp('+91$tenDigits');
      state = state.copyWith(isBusy: false);
      return const ApiActionResult(success: true);
    } on DeliveryApiException catch (e) {
      state = state.copyWith(isBusy: false, lastApiError: e.displayMessage);
      return ApiActionResult(
        success: false,
        errorCode: e.code,
        errorMessage: e.displayMessage,
        statusCode: e.statusCode,
      );
    } catch (e) {
      state = state.copyWith(isBusy: false);
      return ApiActionResult(
        success: false,
        errorCode: 'PHONE_AUTH_FAILED',
        errorMessage: e.toString(),
      );
    }
  }

  // @req FR-AUTH-03 @req FR-AUTH-05
  bool verifyLoginOtp(String sixDigits) {
    if (sixDigits.length != 6 || sixDigits == '000000') {
      return false;
    }
    state = state.copyWith(
      isAuthenticated: true,
      acceptedTermsVersion: config.termsVersion,
      accountInactive: false,
    );
    return true;
  }

  /// Exchanges Firebase Phone Auth ID token via POST /api/delivery/auth/verify-otp
  /// and stores the returned accessToken in FlutterSecureStorage.
  Future<ApiActionResult> verifyLoginOtpAsync(String sixDigits) async {
    if (!state.isOnlineConnectivity) {
      return const ApiActionResult(
        success: false,
        errorCode: 'OFFLINE',
        errorMessage: 'Connect to the internet to continue.',
      );
    }
    if (!_useLiveApi) {
      final ok = verifyLoginOtp(sixDigits);
      return ok
          ? const ApiActionResult(success: true)
          : const ApiActionResult(
              success: false,
              errorCode: 'INVALID_OTP',
              errorMessage: 'Invalid OTP code entered. Please try again.',
            );
    }

    state = state.copyWith(isBusy: true, clearLastApiError: true);
    try {
      final authService = phoneAuthService ?? DevPhoneAuthService();
      final idToken = await authService.verifyOtpAndGetIdToken(sixDigits);
      final session = await repository!.verifyOtpAndPersistSession(idToken);
      state = state.copyWith(
        isAuthenticated: true,
        acceptedTermsVersion: config.termsVersion,
        accountInactive: false,
        rider: session.rider,
        workStatus: session.rider.derivedWorkStatus,
        isBusy: false,
      );
      // Post-verification refreshes must not block login. The session is
      // already established (token persisted); profile/orders/push-token can
      // be retried lazily from the home shell.
      try {
        await refreshProfileAsync();
      } catch (_) {}
      try {
        await refreshOrdersAsync();
      } catch (_) {}
      try {
        await registerPushTokenAsync();
      } catch (_) {}
      return const ApiActionResult(success: true);
    } on DeliveryApiException catch (e) {
      debugPrint('VERIFY_LOGIN_OTP_API_ERR: ${e.code} | ${e.displayMessage}');
      state = state.copyWith(
        isBusy: false,
        accountInactive: e.isForbidden,
        lastApiError: e.displayMessage,
      );
      return ApiActionResult(
        success: false,
        errorCode: e.code,
        errorMessage: e.displayMessage,
        statusCode: e.statusCode,
      );
    } catch (e) {
      debugPrint('VERIFY_LOGIN_OTP_ERR: $e');
      state = state.copyWith(isBusy: false);
      return ApiActionResult(
        success: false,
        errorCode: 'VERIFY_FAILED',
        errorMessage: 'Verification failed. Please try again.',
      );
    }
  }

  // @req FR-AUTH-09 @req FR-AUTH-10
  bool tryLogout() {
    if (state.heldOrders.any((o) => o.isNonTerminal)) {
      return false;
    }
    _stopLocationPingLoop();
    locationTracker?.stop();
    state = state.copyWith(
      isAuthenticated: false,
      workStatus: WorkStatus.offline,
      clearActiveNotice: true,
    );
    return true;
  }

  /// Calls POST /api/delivery/auth/logout and deletes stored accessToken.
  Future<bool> logoutAsync() async {
    if (state.heldOrders.any((o) => o.isNonTerminal)) {
      return false;
    }
    _stopLocationPingLoop();
    locationTracker?.stop();
    if (_useLiveApi) {
      try {
        await repository!.logout();
      } catch (_) {
        // Stateless logout acknowledgement; local token cleared by repository.
      }
    }
    _hasLoadedOrdersOnce = false;
    state = state.copyWith(
      isAuthenticated: false,
      workStatus: WorkStatus.offline,
      heldOrders: const [],
      historyOrders: const [],
      notifications: const [],
      clearActiveNotice: true,
    );
    return true;
  }

  /// Clears the inactive-account lock and any stored session token so the
  /// rider can return to the Login screen without GoRouter redirecting back.
  Future<void> returnToLoginFromInactiveAsync() async {
    _stopLocationPingLoop();
    locationTracker?.stop();
    if (_useLiveApi) {
      try {
        await repository!.logout();
      } catch (_) {
        // Ensure local reset always proceeds even if the network/server fails.
      }
    }
    _hasLoadedOrdersOnce = false;
    state = state.copyWith(
      isAuthenticated: false,
      accountInactive: false,
      workStatus: WorkStatus.offline,
      heldOrders: const [],
      historyOrders: const [],
      notifications: const [],
      clearLastApiError: true,
      clearActiveNotice: true,
    );
  }

  /// GET /api/delivery/profile
  Future<void> refreshProfileAsync() async {
    if (!_useLiveApi) return;
    try {
      final profile = await repository!.fetchProfile();
      if (!mounted) return;
      final inactive = !profile.isActive ||
          profile.partnerStatus == DeliveryPartnerStatus.suspended;
      final nextWorkStatus =
          inactive ? WorkStatus.offline : profile.derivedWorkStatus;
      final mergedRider = profile.name.trim().isEmpty &&
              state.rider.name.trim().isNotEmpty &&
              state.rider.id.isNotEmpty
          ? profile.copyWith(
              name: state.rider.name,
              mobileNumber: profile.mobileNumber.isEmpty
                  ? state.rider.mobileNumber
                  : profile.mobileNumber,
            )
          : profile;
      state = state.copyWith(
        rider: mergedRider,
        accountInactive: inactive,
        workStatus: nextWorkStatus,
        clearLastApiError: true,
      );
      if (nextWorkStatus == WorkStatus.online &&
          state.hasLocationPermissionForOnline) {
        _startLocationPingLoop();
      } else {
        _stopLocationPingLoop();
      }
    } on DeliveryApiException catch (e) {
      if (!mounted) return;
      _handleApiError(e);
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        lastApiError: 'Unable to load rider profile. Pull to retry.',
      );
    }
  }

  /// Syncs native location permission status into [RiderAppState.locationPermission].
  Future<void> syncLocationPermissionAsync() async {
    if (locationPermissionService == null) return;
    final result = await locationPermissionService!.checkPermission();
    if (!mounted || result == LocationPermissionResult.unknown) return;
    final mapped = _mapPermissionResult(result);
    if (state.locationPermission != mapped) {
      state = state.copyWith(locationPermission: mapped);
    }
  }

  Future<void> openLocationSettings() async {
    await locationPermissionService?.openAppSettings();
  }

  LocationPermissionLevel _mapPermissionResult(LocationPermissionResult result) {
    return switch (result) {
      LocationPermissionResult.granted =>
          LocationPermissionLevel.alwaysGranted,
      LocationPermissionResult.whileInUseGranted =>
          LocationPermissionLevel.whileInUseOnly,
      LocationPermissionResult.permanentlyDenied =>
          LocationPermissionLevel.permanentlyDenied,
      LocationPermissionResult.servicesDisabled =>
          LocationPermissionLevel.servicesDisabled,
      LocationPermissionResult.denied => LocationPermissionLevel.denied,
      LocationPermissionResult.unknown => LocationPermissionLevel.denied,
    };
  }

  /// Requests native "always" location permission and updates state.
  /// Returns the native permission result so the UI can show appropriate feedback.
  Future<LocationPermissionResult> setLocationPermission(
    LocationPermissionLevel requestedLevel,
  ) async {
    // If no native service is wired (e.g. tests/mock), just set the enum directly.
    if (locationPermissionService == null) {
      final level = switch (requestedLevel) {
        LocationPermissionLevel.alwaysGranted =>
            LocationPermissionLevel.alwaysGranted,
        LocationPermissionLevel.whileInUseOnly =>
            LocationPermissionLevel.whileInUseOnly,
        _ => LocationPermissionLevel.denied,
      };
      state = state.copyWith(locationPermission: level);
      return switch (level) {
        LocationPermissionLevel.alwaysGranted =>
            LocationPermissionResult.granted,
        LocationPermissionLevel.whileInUseOnly =>
            LocationPermissionResult.whileInUseGranted,
        _ => LocationPermissionResult.denied,
      };
    }

    final result = await locationPermissionService!.requestAlwaysPermission();
    final level = _mapPermissionResult(result);

    state = state.copyWith(locationPermission: level);
    return result;
  }

  // @req FR-DASH-01
  bool tryGoOnline() {
    if (!state.hasLocationPermissionForOnline) {
      return false;
    }
    state = state.copyWith(workStatus: WorkStatus.online);
    return true;
  }

  /// PATCH /api/delivery/status -> {"status": "AVAILABLE"}
  Future<ApiActionResult> tryGoOnlineAsync() async {
    if (!state.hasLocationPermissionForOnline) {
      return const ApiActionResult(
        success: false,
        errorCode: 'LOCATION_PERMISSION_REQUIRED',
        errorMessage: 'Allow location permission to go online.',
      );
    }
    if (!state.isOnlineConnectivity) {
      return const ApiActionResult(
        success: false,
        errorCode: 'OFFLINE',
        errorMessage: 'Connect to the internet to continue.',
      );
    }
    if (!_useLiveApi) {
      tryGoOnline();
      return const ApiActionResult(success: true);
    }
    try {
      final resStatus = await repository!.updateAvailabilityStatus(
        DeliveryPartnerStatus.available,
      );
      if (!mounted) return const ApiActionResult(success: true);
      if (resStatus == DeliveryPartnerStatus.offline) {
        state = state.copyWith(
          workStatus: WorkStatus.offline,
          rider: state.rider.copyWith(partnerStatus: resStatus),
        );
        return const ApiActionResult(
          success: false,
          errorCode: 'STATUS_OFFLINE',
          errorMessage: 'Unable to switch to Online on server. Please try again.',
        );
      }
      state = state.copyWith(
        workStatus: WorkStatus.online,
        rider: state.rider.copyWith(partnerStatus: resStatus),
        clearLastApiError: true,
      );
      _startLocationPingLoop();
      unawaited(sendCurrentLocationPing());
      unawaited(refreshOrdersAsync());
      return const ApiActionResult(success: true);
    } on DeliveryApiException catch (e) {
      _handleApiError(e);
      return ApiActionResult(
        success: false,
        errorCode: e.code,
        errorMessage: e.displayMessage,
        statusCode: e.statusCode,
      );
    } catch (e) {
      state = state.copyWith(isBusy: false, lastApiError: e.toString());
      return const ApiActionResult(
        success: false,
        errorCode: 'CONNECTION_ERROR',
        errorMessage: 'Connection timed out. Please check your internet and try again.',
      );
    }
  }

  // @req FR-DASH-02
  bool tryGoOffline() {
    if (state.heldOrders.any((o) => o.isNonTerminal)) {
      return false;
    }
    _stopLocationPingLoop();
    state = state.copyWith(workStatus: WorkStatus.offline);
    return true;
  }

  /// PATCH /api/delivery/status -> {"status": "OFFLINE"}
  Future<ApiActionResult> tryGoOfflineAsync() async {
    if (state.heldOrders.any((o) => o.isNonTerminal)) {
      return const ApiActionResult(
        success: false,
        errorCode: 'ACTIVE_DELIVERY_EXISTS',
        errorMessage: 'Complete your active delivery first.',
      );
    }
    if (!_useLiveApi) {
      tryGoOffline();
      return const ApiActionResult(success: true);
    }
    if (!state.isOnlineConnectivity) {
      return const ApiActionResult(
        success: false,
        errorCode: 'OFFLINE',
        errorMessage: 'Connect to the internet to continue.',
      );
    }
    try {
      final resStatus = await repository!.updateAvailabilityStatus(
        DeliveryPartnerStatus.offline,
      );
      _stopLocationPingLoop();
      state = state.copyWith(
        workStatus: WorkStatus.offline,
        rider: state.rider.copyWith(partnerStatus: resStatus),
        clearLastApiError: true,
      );
      return const ApiActionResult(success: true);
    } on DeliveryApiException catch (e) {
      _handleApiError(e);
      return ApiActionResult(
        success: false,
        errorCode: e.code,
        errorMessage: e.displayMessage,
        statusCode: e.statusCode,
      );
    }
  }

  void dismissBatteryGuide() {
    state = state.copyWith(batteryGuideDismissed: true);
  }

  void setConnectivity(bool online) {
    final wasOffline = !state.isOnlineConnectivity;
    if (online && wasOffline) {
      if (_useLiveApi) {
        state = state.copyWith(isOnlineConnectivity: true);
        unawaited(refreshProfileAsync());
        unawaited(refreshOrdersAsync());
        return;
      }
      if (state.pendingSyncCount > 0) {
        // @req FR-OFF-03 Sync queued optimistic transitions (mock mode)
        final synced = state.heldOrders
            .map((o) => o.copyWith(pendingSync: false))
            .toList();
        state = state.copyWith(
          isOnlineConnectivity: true,
          pendingSyncCount: 0,
          heldOrders: synced,
        );
        return;
      }
    }
    state = state.copyWith(isOnlineConnectivity: online);
  }

  void setPreferredNavApp(PreferredNavApp app) {
    state = state.copyWith(preferredNavApp: app);
  }

  void clearNotice() {
    state = state.copyWith(clearActiveNotice: true);
  }

  /// GET /api/delivery/orders
  Future<void> refreshOrdersAsync() async {
    if (!_useLiveApi) {
      refreshOrders();
      return;
    }
    try {
      final previousHeld = state.heldOrders;
      final snapshot = await repository!.fetchOrders(
        existingHeld: previousHeld,
        existingHistory: state.historyOrders,
      );
      if (!mounted) return;
      final nextNotifications = _mergeOrderNotifications(
        existing: state.notifications,
        previousHeld: previousHeld,
        nextHeld: snapshot.heldOrders,
        nextHistory: snapshot.historyOrders,
        isInitialLoad: !_hasLoadedOrdersOnce,
      );
      _hasLoadedOrdersOnce = true;
      state = state.copyWith(
        heldOrders: snapshot.heldOrders,
        historyOrders: snapshot.historyOrders,
        notifications: nextNotifications,
        clearLastApiError: true,
      );
      _syncWorkerLocationTracker();
    } on DeliveryApiException catch (e) {
      if (!mounted) return;
      _handleApiError(e);
    }
  }

  /// GET /api/delivery/orders/{deliveryId}
  Future<Order?> fetchOrderDetailAsync(String deliveryId) async {
    if (!_useLiveApi) return findOrderById(deliveryId);
    try {
      final existing = findOrderById(deliveryId);
      final updatedOrder =
          await repository!.fetchOrderDetail(deliveryId, existing: existing);
      if (updatedOrder.isTerminal) {
        final nextHeld =
            state.heldOrders.where((o) => o.id != deliveryId).toList();
        final nextHistory = [
          updatedOrder,
          ...state.historyOrders.where((o) => o.id != deliveryId),
        ];
        state = state.copyWith(heldOrders: nextHeld, historyOrders: nextHistory);
      } else {
        final idx = state.heldOrders.indexWhere((o) => o.id == deliveryId);
        final nextHeld = List<Order>.from(state.heldOrders);
        if (idx == -1) {
          nextHeld.add(updatedOrder);
        } else {
          nextHeld[idx] = updatedOrder;
        }
        state = state.copyWith(heldOrders: nextHeld);
      }
      _syncWorkerLocationTracker();
      return updatedOrder;
    } on DeliveryApiException catch (e) {
      _handleApiError(e);
      return findOrderById(deliveryId);
    }
  }

  Future<GeoCoordinates?> _currentCoordsOrNull() async {
    if (locationProvider == null) return null;
    try {
      return await locationProvider!.getCurrentLocation();
    } catch (_) {
      return null;
    }
  }

  // @req FR-ASSIGN-08 @req FR-FLOW-01
  bool acceptOrder(String orderId) {
    final idx = state.heldOrders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return false;
    final order = state.heldOrders[idx];
    if (!OrderStateMachine.canRiderTransition(
      order.status,
      OrderStatus.accepted,
    )) {
      return false;
    }
    final updated = List<Order>.from(state.heldOrders);
    updated[idx] = order.copyWith(
      status: OrderStatus.accepted,
      apiStatus: DeliveryStatus.accepted,
      acceptedAt: clock.nowUtc(),
      pendingSync: !state.isOnlineConnectivity,
    );
    state = state.copyWith(
      heldOrders: updated,
      pendingSyncCount:
          state.pendingSyncCount + (state.isOnlineConnectivity ? 0 : 1),
    );
    return true;
  }

  /// POST /api/delivery/orders/{deliveryId}/accept
  Future<ApiActionResult> acceptOrderAsync(String deliveryId) async {
    if (!state.isOnlineConnectivity) {
      return const ApiActionResult(
        success: false,
        errorCode: 'OFFLINE',
        errorMessage: 'Connect to the internet to continue.',
      );
    }
    if (!_useLiveApi) {
      final ok = acceptOrder(deliveryId);
      return ApiActionResult(success: ok);
    }
    try {
      final coords = await _currentCoordsOrNull();
      final rawRes = await repository!.executeOrderAction(
        deliveryId: deliveryId,
        action: DeliveryAction.accept,
        request: DeliveryActionRequest(
          latitude: coords?.latitude,
          longitude: coords?.longitude,
        ),
      );
      final res = (!rawRes.hasExplicitStatus ||
              rawRes.status == DeliveryStatus.assigned)
          ? DeliveryActionResponse(
              id: rawRes.id.isNotEmpty ? rawRes.id : deliveryId,
              status: DeliveryStatus.accepted,
              acceptedAt: rawRes.acceptedAt ?? clock.nowUtc(),
              pickedUpAt: rawRes.pickedUpAt,
              outForDeliveryAt: rawRes.outForDeliveryAt,
              deliveredAt: rawRes.deliveredAt,
              failedAt: rawRes.failedAt,
              failureReason: rawRes.failureReason,
            )
          : rawRes;
      final idx = state.heldOrders.indexWhere((o) => o.id == deliveryId);
      if (idx != -1) {
        final updated = List<Order>.from(state.heldOrders);
        updated[idx] = updated[idx].applyActionResponse(res);
        state = state.copyWith(heldOrders: updated, clearLastApiError: true);
        _syncWorkerLocationTracker();
      } else {
        await refreshOrdersAsync();
      }
      return const ApiActionResult(success: true);
    } on DeliveryApiException catch (e) {
      _handleApiError(e);
      return ApiActionResult(
        success: false,
        errorCode: e.code,
        errorMessage: e.displayMessage,
        statusCode: e.statusCode,
      );
    } catch (e) {
      state = state.copyWith(isBusy: false, lastApiError: e.toString());
      return ApiActionResult(
        success: false,
        errorCode: 'ACCEPT_FAILED',
        errorMessage: 'Unable to accept order. Please try again.',
      );
    }
  }

  // @req FR-REJECT-01 @req FR-REJECT-05 @req FR-OFF-06
  bool rejectOrder(String orderId, {RejectReasonCode? reason}) {
    if (!state.isOnlineConnectivity) return false;
    final idx = state.heldOrders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return false;
    final order = state.heldOrders[idx];
    if (!OrderStateMachine.canReject(order.status)) return false;

    final updated = List<Order>.from(state.heldOrders)..removeAt(idx);
    state = state.copyWith(heldOrders: updated);
    return true;
  }

  /// POST /api/delivery/orders/{deliveryId}/fail
  Future<ApiActionResult> rejectOrderAsync(
    String deliveryId, {
    RejectReasonCode? reason,
  }) async {
    if (!state.isOnlineConnectivity) {
      return const ApiActionResult(
        success: false,
        errorCode: 'OFFLINE',
        errorMessage: 'Connect to the internet to continue.',
      );
    }
    if (!_useLiveApi) {
      final ok = rejectOrder(deliveryId, reason: reason);
      return ApiActionResult(success: ok);
    }
    try {
      final coords = await _currentCoordsOrNull();
      final res = await repository!.executeOrderAction(
        deliveryId: deliveryId,
        action: DeliveryAction.fail,
        request: DeliveryActionRequest(
          reason: reason?.label ?? 'Rejected by rider',
          latitude: coords?.latitude,
          longitude: coords?.longitude,
        ),
      );
      final idx = state.heldOrders.indexWhere((o) => o.id == deliveryId);
      if (idx != -1) {
        final failed = state.heldOrders[idx].applyActionResponse(res);
        final remaining = List<Order>.from(state.heldOrders)..removeAt(idx);
        state = state.copyWith(
          heldOrders: remaining,
          historyOrders: [failed, ...state.historyOrders],
          clearLastApiError: true,
        );
        _syncWorkerLocationTracker();
      }
      return const ApiActionResult(success: true);
    } on DeliveryApiException catch (e) {
      _handleApiError(e);
      return ApiActionResult(
        success: false,
        errorCode: e.code,
        errorMessage: e.displayMessage,
        statusCode: e.statusCode,
      );
    } catch (e) {
      state = state.copyWith(isBusy: false, lastApiError: e.toString());
      return ApiActionResult(
        success: false,
        errorCode: 'REJECT_FAILED',
        errorMessage: 'Unable to reject order. Please try again.',
      );
    }
  }

  // @req FR-STACK-03 Transition all accepted orders together
  bool markAllReachedRestaurant() {
    final accepted = state.acceptedOrders;
    if (accepted.isEmpty) return false;
    final now = clock.nowUtc();
    var addedPending = 0;
    final updated = state.heldOrders.map((o) {
      if (o.status == OrderStatus.accepted) {
        if (!state.isOnlineConnectivity) addedPending++;
        return o.copyWith(
          status: OrderStatus.reachedRestaurant,
          reachedRestaurantAt: now,
          pendingSync: !state.isOnlineConnectivity,
        );
      }
      return o;
    }).toList();
    state = state.copyWith(
      heldOrders: updated,
      pendingSyncCount: state.pendingSyncCount + addedPending,
    );
    return true;
  }

  bool markOrderReachedRestaurant(String orderId) {
    final idx = state.heldOrders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return false;
    final order = state.heldOrders[idx];
    if (!OrderStateMachine.canRiderTransition(
      order.status,
      OrderStatus.reachedRestaurant,
    )) {
      return false;
    }
    final updated = List<Order>.from(state.heldOrders);
    updated[idx] = order.copyWith(
      status: OrderStatus.reachedRestaurant,
      reachedRestaurantAt: clock.nowUtc(),
      pendingSync: !state.isOnlineConnectivity,
    );
    state = state.copyWith(
      heldOrders: updated,
      pendingSyncCount:
          state.pendingSyncCount + (state.isOnlineConnectivity ? 0 : 1),
    );
    return true;
  }

  // @req FR-STACK-04 @req FR-STACK-05
  bool confirmPickup(String orderId) {
    final idx = state.heldOrders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return false;
    final order = state.heldOrders[idx];
    if (!OrderStateMachine.canRiderTransition(
      order.status,
      OrderStatus.pickedUp,
    )) {
      return false;
    }
    final updated = List<Order>.from(state.heldOrders);
    updated[idx] = order.copyWith(
      status: OrderStatus.pickedUp,
      apiStatus: DeliveryStatus.pickedUp,
      pickedUpAt: clock.nowUtc(),
      pendingSync: !state.isOnlineConnectivity,
    );
    _recomputeDeliverySequence(updated);

    state = state.copyWith(
      heldOrders: updated,
      pendingSyncCount:
          state.pendingSyncCount + (state.isOnlineConnectivity ? 0 : 1),
    );
    return true;
  }

  /// POST /api/delivery/orders/{deliveryId}/pickup
  Future<ApiActionResult> confirmPickupAsync(String deliveryId) async {
    if (!_useLiveApi) {
      final ok = confirmPickup(deliveryId);
      return ApiActionResult(success: ok);
    }
    if (!state.isOnlineConnectivity) {
      return const ApiActionResult(
        success: false,
        errorCode: 'OFFLINE',
        errorMessage: 'Connect to the internet to continue.',
      );
    }
    try {
      final coords = await _currentCoordsOrNull();
      final res = await repository!.executeOrderAction(
        deliveryId: deliveryId,
        action: DeliveryAction.pickup,
        request: DeliveryActionRequest(
          latitude: coords?.latitude,
          longitude: coords?.longitude,
        ),
      );
      final idx = state.heldOrders.indexWhere((o) => o.id == deliveryId);
      if (idx != -1) {
        final updated = List<Order>.from(state.heldOrders);
        updated[idx] = updated[idx].applyActionResponse(res);
        _recomputeDeliverySequence(updated);
        state = state.copyWith(heldOrders: updated, clearLastApiError: true);
        _syncWorkerLocationTracker();
      }
      return const ApiActionResult(success: true);
    } on DeliveryApiException catch (e) {
      _handleApiError(e);
      return ApiActionResult(
        success: false,
        errorCode: e.code,
        errorMessage: e.displayMessage,
        statusCode: e.statusCode,
      );
    }
  }

  void _recomputeDeliverySequence(List<Order> updated) {
    final picked = updated
        .where(
          (o) =>
              o.status == OrderStatus.pickedUp ||
              o.status == OrderStatus.reachedCustomer,
        )
        .toList()
      ..sort((a, b) {
        final cmp = a.dropDistanceKm.compareTo(b.dropDistanceKm);
        if (cmp != 0) return cmp;
        return (a.assignedAt ?? a.createdAt)
            .compareTo(b.assignedAt ?? b.createdAt);
      });

    for (var i = 0; i < picked.length; i++) {
      final pos = updated.indexWhere((o) => o.id == picked[i].id);
      updated[pos] = updated[pos].copyWith(deliverySeq: i + 1);
    }
  }

  /// POST /api/delivery/orders/{deliveryId}/out-for-delivery
  Future<ApiActionResult> markOutForDeliveryAsync(String deliveryId) async {
    final idx = state.heldOrders.indexWhere((o) => o.id == deliveryId);
    if (idx == -1) {
      return const ApiActionResult(
        success: false,
        errorCode: 'NOT_FOUND',
        errorMessage: 'Delivery not found.',
      );
    }
    if (!_useLiveApi) {
      final updated = List<Order>.from(state.heldOrders);
      updated[idx] = updated[idx].copyWith(
        apiStatus: DeliveryStatus.outForDelivery,
        outForDeliveryAt: clock.nowUtc(),
      );
      state = state.copyWith(heldOrders: updated);
      return const ApiActionResult(success: true);
    }
    if (!state.isOnlineConnectivity) {
      return const ApiActionResult(
        success: false,
        errorCode: 'OFFLINE',
        errorMessage: 'Connect to the internet to continue.',
      );
    }
    try {
      final coords = await _currentCoordsOrNull();
      final res = await repository!.executeOrderAction(
        deliveryId: deliveryId,
        action: DeliveryAction.outForDelivery,
        request: DeliveryActionRequest(
          latitude: coords?.latitude,
          longitude: coords?.longitude,
        ),
      );
      final updated = List<Order>.from(state.heldOrders);
      updated[idx] = updated[idx].applyActionResponse(res);
      state = state.copyWith(heldOrders: updated, clearLastApiError: true);
      _syncWorkerLocationTracker();
      return const ApiActionResult(success: true);
    } on DeliveryApiException catch (e) {
      _handleApiError(e);
      return ApiActionResult(
        success: false,
        errorCode: e.code,
        errorMessage: e.displayMessage,
        statusCode: e.statusCode,
      );
    }
  }

  // @req FR-STACK-06 @req FR-OFF-06
  bool swapDeliverySequence() {
    if (!state.isOnlineConnectivity) return false;
    if (!OrderStateMachine.canSwapSequence(
      state.heldOrders.map((o) => o.status).toList(),
    )) {
      return false;
    }
    final updated = state.heldOrders.map((o) {
      if (o.deliverySeq == 1) return o.copyWith(deliverySeq: 2);
      if (o.deliverySeq == 2) return o.copyWith(deliverySeq: 1);
      return o;
    }).toList();
    state = state.copyWith(heldOrders: updated);
    return true;
  }

  // @req FR-STACK-07
  bool markReachedCustomer(String orderId) {
    final idx = state.heldOrders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return false;
    final order = state.heldOrders[idx];
    // Idempotent: already at customer stop -> allow entering OTP screen.
    if (order.status == OrderStatus.reachedCustomer) return true;
    final canAdvance = OrderStateMachine.canRiderTransition(
          order.status,
          OrderStatus.reachedCustomer,
        ) ||
        order.apiStatus == DeliveryStatus.outForDelivery;
    if (!canAdvance) return false;

    final updated = List<Order>.from(state.heldOrders);
    updated[idx] = order.copyWith(
      status: OrderStatus.reachedCustomer,
      reachedCustomerAt: order.reachedCustomerAt ?? clock.nowUtc(),
      pendingSync: !state.isOnlineConnectivity,
    );
    state = state.copyWith(
      heldOrders: updated,
      pendingSyncCount:
          state.pendingSyncCount + (state.isOnlineConnectivity ? 0 : 1),
    );
    return true;
  }

  /// Ensures backend order is OUT_FOR_DELIVERY before entering DeliveryOtpScreen.
  Future<ApiActionResult> markReachedCustomerAsync(String deliveryId) async {
    if (_useLiveApi && !state.isOnlineConnectivity) {
      return const ApiActionResult(
        success: false,
        errorCode: 'OFFLINE',
        errorMessage: 'Connect to the internet to continue.',
      );
    }
    final idx = state.heldOrders.indexWhere((o) => o.id == deliveryId);
    if (idx == -1) {
      return const ApiActionResult(
        success: false,
        errorCode: 'NOT_FOUND',
        errorMessage: 'Order not found.',
      );
    }
    final order = state.heldOrders[idx];
    if (_useLiveApi && order.apiStatus != DeliveryStatus.outForDelivery) {
      final outRes = await markOutForDeliveryAsync(deliveryId);
      if (!outRes.success) {
        // Recover cleanly if backend already moved this order to OUT_FOR_DELIVERY.
        if (outRes.statusCode == 409 ||
            outRes.errorCode == 'INVALID_TRANSITION') {
          final refreshed = await fetchOrderDetailAsync(deliveryId);
          if (refreshed?.apiStatus != DeliveryStatus.outForDelivery) {
            return outRes;
          }
        } else {
          return outRes;
        }
      }
    }
    final ok = markReachedCustomer(deliveryId);
    return ApiActionResult(
      success: ok,
      errorCode: ok ? null : 'INVALID_TRANSITION',
      errorMessage: ok
          ? null
          : 'Unable to mark reached customer. Please refresh the order and try again.',
    );
  }

  // @req FR-PAY-02 @req FR-PAY-03
  bool confirmCashCollected(String orderId) {
    final idx = state.heldOrders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return false;
    final order = state.heldOrders[idx];
    if (order.paymentType != PaymentType.cod ||
        order.status != OrderStatus.reachedCustomer) {
      return false;
    }
    final updated = List<Order>.from(state.heldOrders);
    updated[idx] = order.copyWith(
      cashCollected: true,
      pendingSync: !state.isOnlineConnectivity,
    );
    state = state.copyWith(
      heldOrders: updated,
      pendingSyncCount:
          state.pendingSyncCount + (state.isOnlineConnectivity ? 0 : 1),
    );
    return true;
  }

  // @req FR-OTP-03..06 @req FR-OTP-09 @req FR-FLOW-05
  OtpVerifyResult verifyDeliveryOtp(String orderId, String otp) {
    if (!state.isOnlineConnectivity) {
      return const OtpVerifyResult(success: false, errorCode: 'OFFLINE');
    }
    final idx = state.heldOrders.indexWhere((o) => o.id == orderId);
    if (idx == -1) {
      return const OtpVerifyResult(success: false, errorCode: 'NOT_FOUND');
    }
    final order = state.heldOrders[idx];
    if (state.currentStop?.id != order.id) {
      return const OtpVerifyResult(
        success: false,
        errorCode: 'NOT_CURRENT_STOP',
      );
    }
    if (order.paymentType == PaymentType.cod && !order.cashCollected) {
      return const OtpVerifyResult(
        success: false,
        errorCode: 'CASH_NOT_CONFIRMED',
      );
    }
    if (order.otpLocked) {
      return const OtpVerifyResult(
        success: false,
        errorCode: 'OTP_LOCKED',
        attemptsLeft: 0,
        locked: true,
      );
    }

    if (!_useLiveApi) {
      return const OtpVerifyResult(
        success: false,
        errorCode: 'LIVE_API_REQUIRED',
        errorMessage: 'Delivery OTP verification requires the live backend.',
      );
    }

    final attempts = order.otpFailedAttempts + 1;
    final locked = attempts >= config.otpMaxAttempts;
    final left =
        (config.otpMaxAttempts - attempts).clamp(0, config.otpMaxAttempts);
    final updated = List<Order>.from(state.heldOrders);
    updated[idx] = order.copyWith(
      otpFailedAttempts: attempts,
      otpLocked: locked,
    );
    state = state.copyWith(heldOrders: updated);
    return OtpVerifyResult(
      success: false,
      errorCode: locked ? 'OTP_LOCKED' : 'OTP_INVALID',
      attemptsLeft: left,
      locked: locked,
    );
  }

  /// POST /api/delivery/orders/{deliveryId}/deliver
  Future<OtpVerifyResult> verifyDeliveryOtpAsync(
    String deliveryId,
    String? otp, {
    String? note,
  }) async {
    if (!state.isOnlineConnectivity) {
      return const OtpVerifyResult(
        success: false,
        errorCode: 'OFFLINE',
        errorMessage: 'Connect to the internet to continue.',
      );
    }
    if (!_useLiveApi) {
      return const OtpVerifyResult(
        success: false,
        errorCode: 'LIVE_API_REQUIRED',
        errorMessage: 'Delivery OTP verification requires the live backend.',
      );
    }
    final idx = state.heldOrders.indexWhere((o) => o.id == deliveryId);
    if (idx == -1) {
      return const OtpVerifyResult(success: false, errorCode: 'NOT_FOUND');
    }
    final order = state.heldOrders[idx];
    if (order.paymentType == PaymentType.cod && !order.cashCollected) {
      return const OtpVerifyResult(
        success: false,
        errorCode: 'CASH_NOT_CONFIRMED',
      );
    }

    try {
      // Ensure backend transitioned PICKED_UP -> OUT_FOR_DELIVERY before deliver
      if (order.apiStatus == DeliveryStatus.pickedUp) {
        final outRes = await markOutForDeliveryAsync(deliveryId);
        if (!outRes.success) {
          return OtpVerifyResult(
            success: false,
            errorCode: outRes.errorCode,
            errorMessage: outRes.errorMessage,
          );
        }
      }

      // Step A (Worker rate-limit guard): verify OTP against worker first.
      if (otp != null &&
          otp.isNotEmpty &&
          workerClient != null &&
          workerClient!.isConfigured) {
        final wRes = await workerClient!.verifyOtp(
          deliveryId: deliveryId,
          otp: otp,
        );
        if (wRes.outcome == WorkerOtpOutcome.locked) {
          final currentIdx =
              state.heldOrders.indexWhere((o) => o.id == deliveryId);
          if (currentIdx != -1) {
            final updated = List<Order>.from(state.heldOrders);
            updated[currentIdx] =
                updated[currentIdx].copyWith(otpLocked: true);
            state = state.copyWith(heldOrders: updated);
          }
          return OtpVerifyResult(
            success: false,
            errorCode: 'OTP_LOCKED',
            locked: true,
            errorMessage:
                'Too many attempts. Try again in ${wRes.retryAfterMinutes} min or contact the restaurant.',
          );
        }
        if (wRes.outcome == WorkerOtpOutcome.invalidOtp) {
          final msg = wRes.attemptsRemaining != null
              ? 'Invalid OTP. Attempts left: ${wRes.attemptsRemaining}'
              : 'Invalid OTP. Please ask the customer to check their order screen.';
          return OtpVerifyResult(
            success: false,
            errorCode: 'INVALID_OTP',
            attemptsLeft: wRes.attemptsRemaining,
            errorMessage: msg,
          );
        }
        // verified or fallbackToPos -> proceed to Step B (POS source of truth).
      }

      // Step B (Source-of-truth commit in Postgres).
      final coords = await _currentCoordsOrNull();
      final res = await repository!.executeOrderAction(
        deliveryId: deliveryId,
        action: DeliveryAction.deliver,
        request: DeliveryActionRequest(
          otp: (otp != null && otp.isNotEmpty) ? otp : null,
          note: note,
          codCollected:
              order.paymentType == PaymentType.cod ? order.cashCollected : null,
          latitude: coords?.latitude,
          longitude: coords?.longitude,
        ),
      );
      final currentIdx = state.heldOrders.indexWhere((o) => o.id == deliveryId);
      if (currentIdx != -1) {
        final completed = state.heldOrders[currentIdx]
            .applyActionResponse(res)
            .copyWith(
              status: OrderStatus.delivered,
              clearDeliverySeq: true,
              clearCancelRequest: true,
            );
        _finalizeDeliveredOrder(currentIdx, completed);
      }
      unawaited(refreshOrdersAsync());
      return const OtpVerifyResult(success: true);
    } on DeliveryApiException catch (e) {
      _handleApiError(e);
      final isLocked = e.code.contains('LOCKED');
      if (isLocked) {
        final currentIdx =
            state.heldOrders.indexWhere((o) => o.id == deliveryId);
        if (currentIdx != -1) {
          final updated = List<Order>.from(state.heldOrders);
          updated[currentIdx] = updated[currentIdx].copyWith(otpLocked: true);
          state = state.copyWith(heldOrders: updated);
        }
      }
      if (e.statusCode == 409 || e.code == 'INVALID_TRANSITION') {
        unawaited(fetchOrderDetailAsync(deliveryId));
      }
      return OtpVerifyResult(
        success: false,
        errorCode: e.code,
        errorMessage: e.displayMessage,
        locked: isLocked,
      );
    } catch (_) {
      return const OtpVerifyResult(
        success: false,
        errorCode: 'NETWORK_ERROR',
        errorMessage: 'Network error. Please check your connection and retry.',
      );
    }
  }

  void _finalizeDeliveredOrder(int idx, Order completed) {
    final remaining = List<Order>.from(state.heldOrders)..removeAt(idx);
    for (var i = 0; i < remaining.length; i++) {
      if (remaining[i].status == OrderStatus.pickedUp ||
          remaining[i].status == OrderStatus.reachedCustomer) {
        remaining[i] = remaining[i].copyWith(deliverySeq: 1);
      }
    }
    state = state.copyWith(
      heldOrders: remaining,
      historyOrders: [completed, ...state.historyOrders],
      lastCompletedOrderId: completed.id,
      clearLastApiError: true,
    );
    _syncWorkerLocationTracker();
  }

  // @req FR-OTP-08
  bool resendDeliveryOtp(String orderId) {
    if (!state.isOnlineConnectivity) return false;
    final idx = state.heldOrders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return false;
    final order = state.heldOrders[idx];
    if (order.otpResendCount >= config.otpResendMax) return false;
    final updated = List<Order>.from(state.heldOrders);
    updated[idx] = order.copyWith(otpResendCount: order.otpResendCount + 1);
    state = state.copyWith(heldOrders: updated);
    return true;
  }

  // @req FR-RCANCEL-01..04
  bool submitCancelRequest(
    String orderId, {
    required CancelReasonCode reason,
    String? note,
  }) {
    if (!state.isOnlineConnectivity) return false;
    final idx = state.heldOrders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return false;
    final order = state.heldOrders[idx];
    if (!OrderStateMachine.canRequestCancel(order.status)) return false;
    if (order.hasPendingCancelRequest) return false;

    final updated = List<Order>.from(state.heldOrders);
    updated[idx] = order.copyWith(
      cancelRequest: RiderCancelRequest(
        id: _uuid.v4(),
        reason: reason,
        note: note?.trim().isEmpty == true ? null : note?.trim(),
        status: CancelRequestStatus.pending,
        createdAt: clock.nowUtc(),
      ),
    );
    state = state.copyWith(heldOrders: updated);
    return true;
  }

  /// POST /api/delivery/orders/{deliveryId}/fail
  Future<ApiActionResult> submitCancelRequestAsync(
    String deliveryId, {
    required CancelReasonCode reason,
    String? note,
  }) async {
    if (!state.isOnlineConnectivity) {
      return const ApiActionResult(
        success: false,
        errorCode: 'OFFLINE',
        errorMessage: 'Connect to the internet to continue.',
      );
    }
    if (!_useLiveApi) {
      final ok = submitCancelRequest(deliveryId, reason: reason, note: note);
      return ApiActionResult(success: ok);
    }
    try {
      final coords = await _currentCoordsOrNull();
      final res = await repository!.executeOrderAction(
        deliveryId: deliveryId,
        action: DeliveryAction.fail,
        request: DeliveryActionRequest(
          reason: reason.label,
          note: note?.trim().isEmpty == true ? null : note?.trim(),
          latitude: coords?.latitude,
          longitude: coords?.longitude,
        ),
      );
      final idx = state.heldOrders.indexWhere((o) => o.id == deliveryId);
      if (idx != -1) {
        final failed = state.heldOrders[idx]
            .applyActionResponse(res)
            .copyWith(status: OrderStatus.failed, clearDeliverySeq: true);
        final remaining = List<Order>.from(state.heldOrders)..removeAt(idx);
        state = state.copyWith(
          heldOrders: remaining,
          historyOrders: [failed, ...state.historyOrders],
          clearLastApiError: true,
        );
        _syncWorkerLocationTracker();
      }
      return const ApiActionResult(success: true);
    } on DeliveryApiException catch (e) {
      _handleApiError(e);
      return ApiActionResult(
        success: false,
        errorCode: e.code,
        errorMessage: e.displayMessage,
        statusCode: e.statusCode,
      );
    }
  }

  bool withdrawCancelRequest(String orderId) {
    if (!state.isOnlineConnectivity) return false;
    final idx = state.heldOrders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return false;
    final updated = List<Order>.from(state.heldOrders);
    updated[idx] = updated[idx].copyWith(clearCancelRequest: true);
    state = state.copyWith(heldOrders: updated);
    return true;
  }

  /// POST /api/delivery/location
  Future<bool> updateLocationAsync({
    required double latitude,
    required double longitude,
  }) async {
    if (!_useLiveApi || !state.isOnlineConnectivity) return false;
    try {
      final res = await repository!.updateLocation(
        latitude: latitude,
        longitude: longitude,
      );
      if (!mounted) return res.ok;
      state = state.copyWith(
        rider: state.rider.copyWith(
          lastLatitude: res.latitude,
          lastLongitude: res.longitude,
          lastLocationAt: clock.nowUtc(),
        ),
      );
      return res.ok;
    } on DeliveryApiException catch (e) {
      if (!mounted) return false;
      _handleApiError(e);
      return false;
    }
  }

  Future<void> sendCurrentLocationPing() async {
    if (!mounted ||
        !_useLiveApi ||
        state.workStatus != WorkStatus.online ||
        !state.hasLocationPermissionForOnline) {
      return;
    }
    final coords = await _currentCoordsOrNull();
    if (!mounted || coords == null) return;
    await updateLocationAsync(
      latitude: coords.latitude,
      longitude: coords.longitude,
    );
  }

  /// POST /api/delivery/push-tokens
  Future<bool> registerPushTokenAsync({String locale = 'en-IN'}) async {
    if (!_useLiveApi || !state.isOnlineConnectivity) return false;
    try {
      return await repository!.registerPushTokenIfAvailable(locale: locale);
    } on DeliveryApiException catch (e) {
      _handleApiError(e);
      return false;
    }
  }

  // @req FR-CALL-01 @req FR-CALL-02
  String? fetchCustomerPhoneForCall(String orderId) {
    if (!state.isOnlineConnectivity) return null;
    final order = state.heldOrders.where((o) => o.id == orderId).firstOrNull;
    if (order == null || !OrderStateMachine.canCallCustomer(order.status)) {
      return null;
    }
    final phone = order.customerPhone?.trim();
    if (phone != null && phone.isNotEmpty) {
      return phone;
    }
    return null;
  }

  // @req FR-NOTIF-01
  List<NotificationItem> _mergeOrderNotifications({
    required List<NotificationItem> existing,
    required List<Order> previousHeld,
    required List<Order> nextHeld,
    required List<Order> nextHistory,
    required bool isInitialLoad,
  }) {
    final now = clock.nowUtc();
    final cutoff = now.subtract(Duration(days: config.notificationRetentionDays));
    final knownIds = existing.map((n) => n.id).toSet();
    final added = <NotificationItem>[];

    final prevHeldById = {for (final o in previousHeld) o.id: o};
    final nextHeldIds = {for (final o in nextHeld) o.id};
    final nextHistoryById = {for (final o in nextHistory) o.id: o};

    void pushUnique(NotificationItem item) {
      if (knownIds.add(item.id)) {
        added.add(item);
      }
    }

    for (final order in nextHeld) {
      final isNew = !prevHeldById.containsKey(order.id);
      final shouldNotify = isInitialLoad
          ? order.status == OrderStatus.assigned
          : isNew;
      if (!shouldNotify) continue;
      final addr = order.deliveryAddress.isNotEmpty
          ? order.deliveryAddress
          : order.locality;
      pushUnique(
        NotificationItem(
          id: 'assign_${order.id}',
          type: NotificationType.assignment,
          title: 'New order assigned (${order.displayNumber})',
          body: addr.isNotEmpty
              ? 'Pickup ready • Drop: $addr'
              : 'Open order details to accept or reject.',
          createdAt: order.assignedAt ?? now,
          orderId: order.id,
        ),
      );
    }

    if (!isInitialLoad) {
      for (final prev in previousHeld) {
        if (nextHeldIds.contains(prev.id)) continue;
        final hist = nextHistoryById[prev.id];
        if (hist != null) {
          if (hist.status == OrderStatus.cancelled ||
              hist.status == OrderStatus.failed) {
            final label = hist.status == OrderStatus.cancelled
                ? 'cancelled'
                : 'failed';
            pushUnique(
              NotificationItem(
                id: '${label}_${hist.id}',
                type: NotificationType.cancelled,
                title: 'Order ${hist.displayNumber} $label',
                body: hist.cancelOrFailReason ??
                    'This order was marked $label.',
                createdAt: hist.cancelledAt ?? hist.failedAt ?? now,
                orderId: hist.id,
              ),
            );
          }
        } else {
          pushUnique(
            NotificationItem(
              id: 'unassign_${prev.id}',
              type: NotificationType.unassigned,
              title: 'Order ${prev.displayNumber} reassigned',
              body: 'This order is no longer assigned to you.',
              createdAt: now,
              orderId: prev.id,
            ),
          );
        }
      }
    }

    final merged = [...added, ...existing]
        .where((n) => !n.createdAt.isBefore(cutoff))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return merged;
  }

  void markNotificationRead(String id) {
    state = state.copyWith(
      notifications: state.notifications
          .map((n) => n.id == id ? n.copyWith(isRead: true) : n)
          .toList(),
    );
  }

  void markAllNotificationsRead() {
    state = state.copyWith(
      notifications:
          state.notifications.map((n) => n.copyWith(isRead: true)).toList(),
    );
  }

  void dismissNotification(String id) {
    state = state.copyWith(
      notifications: state.notifications.where((n) => n.id != id).toList(),
    );
  }

  // @req FR-SUP-01..04
  bool sendSupportMessage(String body) {
    if (!state.isOnlineConnectivity) return false;
    final trimmed = body.trim();
    if (trimmed.isEmpty) return false;
    final msg = SupportMessage(
      id: _uuid.v4(),
      sender: MessageSender.rider,
      body: trimmed,
      createdAt: clock.nowUtc(),
      orderId: state.currentOrder?.id,
    );
    state = state.copyWith(messages: [...state.messages, msg]);
    return true;
  }

  Order? findOrderById(String orderId) {
    return state.heldOrders.where((o) => o.id == orderId).firstOrNull ??
        state.historyOrders.where((o) => o.id == orderId).firstOrNull;
  }

  void refreshOrders() {
    unawaited(refreshOrdersAsync());
  }
}

final appClockProvider = Provider<AppClock>((ref) => const SystemClock());

final riderStateProvider =
    StateNotifierProvider<RiderStateNotifier, RiderAppState>((ref) {
  return RiderStateNotifier(
    config: ref.watch(appConfigProvider),
    clock: ref.watch(appClockProvider),
    repository: ref.watch(deliveryRepositoryProvider),
    phoneAuthService: ref.watch(phoneAuthServiceProvider),
    locationProvider: ref.watch(locationProvider),
    locationPermissionService: ref.watch(locationPermissionServiceProvider),
    workerClient: ref.watch(deliveryWorkerClientProvider),
    locationTracker: ref.watch(locationTrackerServiceProvider),
  );
});
