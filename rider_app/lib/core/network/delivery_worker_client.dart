import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:rider_app/core/config/app_config.dart';
import 'package:rider_app/core/storage/secure_token_storage.dart';

class WorkerLocationPing {
  const WorkerLocationPing({
    required this.deliveryId,
    required this.lat,
    required this.lng,
    this.heading,
    this.speed,
    required this.accuracy,
    required this.ts,
  });

  final String deliveryId;
  final double lat;
  final double lng;
  final double? heading;
  final double? speed;
  final double accuracy;
  final int ts;

  Map<String, dynamic> toJson() => {
        'deliveryId': deliveryId,
        'lat': lat,
        'lng': lng,
        if (heading != null) 'heading': heading,
        if (speed != null) 'speed': speed,
        'accuracy': accuracy,
        'ts': ts,
      };
}

enum WorkerLocationStatus {
  accepted,
  skipped,
  rateLimited,
  unreachable,
}

enum WorkerOtpOutcome {
  verified,
  invalidOtp,
  locked,
  fallbackToPos,
}

class WorkerOtpResult {
  const WorkerOtpResult({
    required this.outcome,
    this.attemptsRemaining,
    this.retryAfterSeconds,
    this.message,
  });

  final WorkerOtpOutcome outcome;
  final int? attemptsRemaining;
  final int? retryAfterSeconds;
  final String? message;

  int get retryAfterMinutes {
    if (retryAfterSeconds == null || retryAfterSeconds! <= 0) return 15;
    return (retryAfterSeconds! / 60).ceil().clamp(1, 120);
  }
}

/// Lightweight HTTP client for `restro-delivery-worker` (live GPS ingestion
/// and Redis-backed OTP rate-limit guard).
class DeliveryWorkerClient {
  DeliveryWorkerClient({
    required this.workerBaseUrl,
    required this.tokenStorage,
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  final String workerBaseUrl;
  final TokenStorage tokenStorage;
  final http.Client _httpClient;

  bool get isConfigured {
    final trimmed = workerBaseUrl.trim();
    return trimmed.isNotEmpty && !trimmed.contains('<your-render-worker>');
  }

  Uri _uri(String path) {
    final base = workerBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final suffix = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$base$suffix');
  }

  Future<Map<String, String>> _headers() async {
    final token = await tokenStorage.readAccessToken();
    return {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  /// POST {WORKER_BASE_URL}/location (timeout: 5s, strictly non-blocking).
  Future<WorkerLocationStatus> sendLocationPing(WorkerLocationPing ping) async {
    if (!isConfigured) return WorkerLocationStatus.unreachable;
    try {
      final response = await _httpClient
          .post(
            _uri('/location'),
            headers: await _headers(),
            body: jsonEncode(ping.toJson()),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 202 ||
          (response.statusCode >= 200 && response.statusCode < 300)) {
        try {
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic> && decoded['accepted'] == false) {
            return WorkerLocationStatus.skipped;
          }
        } catch (_) {
          // Empty or non-JSON 202 still treated as accepted.
        }
        return WorkerLocationStatus.accepted;
      }
      if (response.statusCode == 429) {
        return WorkerLocationStatus.rateLimited;
      }
      debugPrint('Worker /location returned HTTP ${response.statusCode}');
      return WorkerLocationStatus.unreachable;
    } catch (e) {
      debugPrint('Worker /location error (silent retry): $e');
      return WorkerLocationStatus.unreachable;
    }
  }

  /// POST {WORKER_BASE_URL}/otp/verify (timeout: 6s).
  /// Falls back cleanly to POS on CACHE_MISS, timeout, network error, or 5xx.
  Future<WorkerOtpResult> verifyOtp({
    required String deliveryId,
    required String otp,
  }) async {
    if (!isConfigured) {
      return const WorkerOtpResult(outcome: WorkerOtpOutcome.fallbackToPos);
    }
    try {
      final response = await _httpClient
          .post(
            _uri('/otp/verify'),
            headers: await _headers(),
            body: jsonEncode({
              'deliveryId': deliveryId,
              'otp': otp,
            }),
          )
          .timeout(const Duration(seconds: 6));

      Map<String, dynamic> body = const {};
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) body = decoded;
      } catch (_) {}

      final code = (body['code'] as String?)?.trim().toUpperCase();

      if (response.statusCode == 200) {
        if (body['verified'] == true || code == 'CACHE_MISS') {
          return const WorkerOtpResult(outcome: WorkerOtpOutcome.verified);
        }
        return const WorkerOtpResult(outcome: WorkerOtpOutcome.fallbackToPos);
      }

      if (response.statusCode == 404 || code == 'CACHE_MISS') {
        return const WorkerOtpResult(outcome: WorkerOtpOutcome.fallbackToPos);
      }

      if (response.statusCode == 429 || code == 'OTP_LOCKED') {
        final retryAfter = (body['retryAfterSeconds'] as num?)?.toInt() ??
            (body['retryAfter'] as num?)?.toInt() ??
            int.tryParse(response.headers['retry-after'] ?? '');
        return WorkerOtpResult(
          outcome: WorkerOtpOutcome.locked,
          retryAfterSeconds: retryAfter,
          message: body['error'] as String? ?? body['message'] as String?,
        );
      }

      if (response.statusCode == 400 || code == 'INVALID_OTP') {
        final left = (body['attemptsRemaining'] as num?)?.toInt() ??
            (body['attemptsLeft'] as num?)?.toInt();
        return WorkerOtpResult(
          outcome: WorkerOtpOutcome.invalidOtp,
          attemptsRemaining: left,
          message: body['error'] as String? ?? body['message'] as String?,
        );
      }

      // 5xx or unexpected status -> fall back to POS source of truth
      return const WorkerOtpResult(outcome: WorkerOtpOutcome.fallbackToPos);
    } catch (e) {
      debugPrint('Worker /otp/verify fallback to POS: $e');
      return const WorkerOtpResult(outcome: WorkerOtpOutcome.fallbackToPos);
    }
  }
}

final deliveryWorkerClientProvider = Provider<DeliveryWorkerClient>((ref) {
  final config = ref.watch(appConfigProvider);
  final tokenStorage = ref.watch(tokenStorageProvider);
  return DeliveryWorkerClient(
    workerBaseUrl: config.workerBaseUrl,
    tokenStorage: tokenStorage,
  );
});
