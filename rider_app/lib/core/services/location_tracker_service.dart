import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:rider_app/core/network/delivery_worker_client.dart';

class LocationSample {
  const LocationSample({
    required this.latitude,
    required this.longitude,
    this.heading,
    this.speed,
    required this.accuracy,
    required this.timestampMs,
  });

  final double latitude;
  final double longitude;
  final double? heading;
  final double? speed;
  final double accuracy;
  final int timestampMs;
}

typedef PositionFetcher = Future<LocationSample?> Function();
typedef PositionStreamFactory = Stream<LocationSample> Function();

/// Single managed GPS emitter per active delivery for `POST {WORKER_BASE_URL}/location`.
///
/// - Emits every [interval] (default 12s) or on >= [minDistanceMeters] (50m) movement.
/// - Never sends faster than [minSendGap] (2s) to respect worker rate limits.
/// - Skips fixes with `accuracy > maxAccuracyMeters` (100m) client-side.
/// - Strictly non-blocking: 202, 429, and network/timeout errors fail silently.
class LocationTrackerService {
  LocationTrackerService({
    required this.workerClient,
    PositionFetcher? positionFetcher,
    PositionStreamFactory? positionStreamFactory,
    this.interval = const Duration(seconds: 12),
    this.minDistanceMeters = 50.0,
    this.minSendGap = const Duration(seconds: 2),
    this.maxAccuracyMeters = 100.0,
    DateTime Function()? now,
  })  : _positionFetcher = positionFetcher ?? _defaultFetchPosition,
        _positionStreamFactory = positionStreamFactory ??
            (() => _defaultPositionStream(interval: interval)),
        _now = now ?? DateTime.now;

  final DeliveryWorkerClient workerClient;
  final PositionFetcher _positionFetcher;
  final PositionStreamFactory _positionStreamFactory;
  final Duration interval;
  final double minDistanceMeters;
  final Duration minSendGap;
  final double maxAccuracyMeters;
  final DateTime Function() _now;

  String? _activeDeliveryId;
  Timer? _timer;
  StreamSubscription<LocationSample>? _subscription;
  LocationSample? _lastSentSample;
  DateTime? _lastSentAt;
  bool _isSending = false;
  bool _disposed = false;

  String? get activeDeliveryId => _activeDeliveryId;
  bool get isTracking => _activeDeliveryId != null;

  static Future<LocationSample?> _defaultFetchPosition() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
        if (perm == LocationPermission.denied) return null;
      }
      if (perm == LocationPermission.deniedForever) return null;
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return _sampleFromPosition(pos);
    } catch (_) {
      return null;
    }
  }

  /// Builds platform-specific [LocationSettings] so live GPS continues emitting
  /// while the app is minimized or the rider switches to Google Maps.
  ///
  /// - Android: persistent foreground service notification (`enableWakeLock: true`,
  ///   `setOngoing: true`). Cancelling the stream in [stop] dismisses it.
  /// - iOS: best-effort background location updates with visible indicator.
  @visibleForTesting
  static LocationSettings buildLocationSettingsForPlatform(
    TargetPlatform platform, {
    Duration interval = const Duration(seconds: 12),
    int distanceFilter = 25,
  }) {
    if (platform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: distanceFilter,
        intervalDuration: interval,
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'Delivery in progress',
          notificationText: 'Sharing live location with the restaurant',
          enableWakeLock: true,
          setOngoing: true,
        ),
      );
    }
    if (platform == TargetPlatform.iOS || platform == TargetPlatform.macOS) {
      return AppleSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: distanceFilter,
        activityType: ActivityType.automotiveNavigation,
        allowBackgroundLocationUpdates: true,
        pauseLocationUpdatesAutomatically: false,
        showBackgroundLocationIndicator: true,
      );
    }
    return LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: distanceFilter,
    );
  }

  static Stream<LocationSample> _defaultPositionStream({
    Duration interval = const Duration(seconds: 12),
  }) {
    try {
      return Geolocator.getPositionStream(
        locationSettings: buildLocationSettingsForPlatform(
          defaultTargetPlatform,
          interval: interval,
        ),
      ).map(_sampleFromPosition);
    } catch (_) {
      return const Stream.empty();
    }
  }

  static LocationSample _sampleFromPosition(Position pos) {
    return LocationSample(
      latitude: pos.latitude,
      longitude: pos.longitude,
      heading: pos.heading.isFinite ? pos.heading : null,
      speed: pos.speed.isFinite ? pos.speed : null,
      accuracy: pos.accuracy.isFinite ? pos.accuracy : 999.0,
      timestampMs: (pos.timestamp).millisecondsSinceEpoch,
    );
  }

  void start(String deliveryId) {
    if (_disposed || deliveryId.isEmpty) return;
    if (_activeDeliveryId == deliveryId) return;
    stop();
    _activeDeliveryId = deliveryId;
    _lastSentSample = null;
    _lastSentAt = null;

    // Periodic 12-second emit.
    _timer = Timer.periodic(interval, (_) {
      unawaited(_pollAndSend());
    });

    // Immediate distance-triggered emit (>= 50m movement).
    try {
      _subscription = _positionStreamFactory().listen(
        (sample) => unawaited(_handleSample(sample, forceTimeCheck: false)),
        onError: (Object e) {
          debugPrint('Location stream error (ignored): $e');
        },
      );
    } catch (e) {
      debugPrint('Unable to start position stream: $e');
    }

    // Fire an initial fix without blocking the UI.
    unawaited(_pollAndSend());
  }

  Future<void> _pollAndSend() async {
    if (_disposed || _activeDeliveryId == null) return;
    try {
      final sample = await _positionFetcher();
      if (sample != null) {
        await _handleSample(sample, forceTimeCheck: true);
      }
    } catch (e) {
      debugPrint('Location poll failed (ignored): $e');
    }
  }

  /// Processes a single GPS sample; exposed as visibleForTesting for unit tests.
  @visibleForTesting
  Future<bool> handleSampleForTest(
    LocationSample sample, {
    bool forceTimeCheck = false,
  }) =>
      _handleSample(sample, forceTimeCheck: forceTimeCheck);

  Future<bool> _handleSample(
    LocationSample sample, {
    required bool forceTimeCheck,
  }) async {
    final deliveryId = _activeDeliveryId;
    if (_disposed || deliveryId == null) return false;
    if (_isSending) return false;

    // Pre-filter poor accuracy fixes locally.
    if (sample.accuracy > maxAccuracyMeters) {
      return false;
    }

    final now = _now();

    // Never send faster than 1 ping per 2s (worker rate-limits at 429).
    if (_lastSentAt != null && now.difference(_lastSentAt!) < minSendGap) {
      return false;
    }

    if (!forceTimeCheck && _lastSentSample != null) {
      final moved = Geolocator.distanceBetween(
        _lastSentSample!.latitude,
        _lastSentSample!.longitude,
        sample.latitude,
        sample.longitude,
      );
      final elapsed = now.difference(_lastSentAt ?? now);
      if (moved < minDistanceMeters && elapsed < interval) {
        return false;
      }
    }

    _isSending = true;
    try {
      await workerClient.sendLocationPing(
        WorkerLocationPing(
          deliveryId: deliveryId,
          lat: sample.latitude,
          lng: sample.longitude,
          heading: sample.heading,
          speed: sample.speed,
          accuracy: sample.accuracy,
          ts: sample.timestampMs,
        ),
      );
      // Record attempt time even on 429/unreachable so we don't spam retries.
      _lastSentSample = sample;
      _lastSentAt = _now();
      return true;
    } catch (e) {
      debugPrint('Location send failed silently: $e');
      _lastSentAt = _now();
      return false;
    } finally {
      _isSending = false;
    }
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _subscription?.cancel();
    _subscription = null;
    _activeDeliveryId = null;
    _lastSentSample = null;
    _lastSentAt = null;
    _isSending = false;
  }

  void dispose() {
    _disposed = true;
    stop();
  }
}

final locationTrackerServiceProvider = Provider<LocationTrackerService>((ref) {
  final workerClient = ref.watch(deliveryWorkerClientProvider);
  final service = LocationTrackerService(workerClient: workerClient);
  ref.onDispose(service.dispose);
  return service;
});
