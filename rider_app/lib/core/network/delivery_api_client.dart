import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:rider_app/core/config/app_config.dart';
import 'package:rider_app/core/network/delivery_api_exception.dart';
import 'package:rider_app/core/storage/secure_token_storage.dart';
import 'package:rider_app/data/models/delivery_api_models.dart';

/// HTTP client implementing all 9 endpoints of restro-POS Delivery Partner App API
/// (delivery-app-api.json v1.0.0).
class DeliveryApiClient {
  DeliveryApiClient({
    required String baseUrl,
    required this.tokenStorage,
    http.Client? httpClient,
  })  : _baseUrl = _normalizeBaseUrl(baseUrl),
        _httpClient = httpClient ?? http.Client();

  final String _baseUrl;
  final TokenStorage tokenStorage;
  final http.Client _httpClient;

  static String _normalizeBaseUrl(String raw) {
    final trimmed = raw.trim();
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  static const Duration _requestTimeout = Duration(seconds: 20);

  Uri _uri(String path) => Uri.parse('$_baseUrl$path');

  Future<Map<String, String>> _headers({required bool authRequired}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (authRequired) {
      final token = await tokenStorage.readAccessToken();
      if (token == null || token.isEmpty) {
        throw const DeliveryApiException(
          statusCode: 401,
          code: 'UNAUTHORIZED',
          message: 'Missing rider access token.',
        );
      }
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Map<String, dynamic> _decodeObject(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw DeliveryApiException.fromResponse(
        response.statusCode,
        response.body,
      );
    }
    if (response.body.isEmpty) return const {};
    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    throw DeliveryApiException(
      statusCode: response.statusCode,
      code: 'INVALID_RESPONSE',
      message: 'Expected JSON object response.',
    );
  }

  /// 1. POST /api/delivery/auth/verify-otp (authRequired: false)
  Future<VerifyOtpResponse> verifyOtp({required String idToken}) async {
    final response = await _httpClient
        .post(
          _uri('/api/delivery/auth/verify-otp'),
          headers: await _headers(authRequired: false),
          body: jsonEncode({'idToken': idToken}),
        )
        .timeout(_requestTimeout);
    debugPrint('API_STATUS: ${response.statusCode} | BODY: ${response.body}');
    return VerifyOtpResponse.fromJson(_decodeObject(response));
  }

  /// 2. POST /api/delivery/auth/logout (authRequired: true)
  Future<bool> logout() async {
    final response = await _httpClient
        .post(
          _uri('/api/delivery/auth/logout'),
          headers: await _headers(authRequired: true),
        )
        .timeout(_requestTimeout);
    final data = _decodeObject(response);
    return (data['ok'] as bool?) ?? true;
  }

  /// 3. GET /api/delivery/profile (authRequired: true)
  Future<DeliveryPartnerProfileDto> getProfile() async {
    final response = await _httpClient
        .get(
          _uri('/api/delivery/profile'),
          headers: await _headers(authRequired: true),
        )
        .timeout(_requestTimeout);
    debugPrint(
      'PROFILE_STATUS: ${response.statusCode} | BODY: ${response.body}',
    );
    return DeliveryPartnerProfileDto.fromJson(_decodeObject(response));
  }

  /// 4. PATCH /api/delivery/status (authRequired: true)
  Future<StatusUpdateResponse> updateStatus(
    DeliveryPartnerStatus status,
  ) async {
    if (status != DeliveryPartnerStatus.available &&
        status != DeliveryPartnerStatus.offline) {
      throw ArgumentError.value(
        status,
        'status',
        'Only AVAILABLE or OFFLINE may be set via PATCH /api/delivery/status',
      );
    }
    final response = await _httpClient
        .patch(
          _uri('/api/delivery/status'),
          headers: await _headers(authRequired: true),
          body: jsonEncode({'status': status.apiValue}),
        )
        .timeout(_requestTimeout);
    debugPrint(
      'UPDATE_STATUS(${status.apiValue}): ${response.statusCode} | BODY: ${response.body}',
    );
    return StatusUpdateResponse.fromJson(_decodeObject(response));
  }

  /// 5. GET /api/delivery/orders (authRequired: true)
  Future<List<DeliverySummaryDto>> listOrders() async {
    final response = await _httpClient
        .get(
          _uri('/api/delivery/orders'),
          headers: await _headers(authRequired: true),
        )
        .timeout(_requestTimeout);
    debugPrint('LIST_ORDERS: ${response.statusCode} | BODY: ${response.body}');
    final data = _decodeObject(response);
    final rawList = (data['deliveries'] as List?) ??
        (data['orders'] as List?) ??
        (data['data'] as List?) ??
        const [];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map(DeliverySummaryDto.fromJson)
        .toList(growable: false);
  }

  /// 6. GET /api/delivery/orders/{deliveryId} (authRequired: true)
  Future<DeliveryDetailDto> getOrderDetail(String deliveryId) async {
    final response = await _httpClient
        .get(
          _uri('/api/delivery/orders/$deliveryId'),
          headers: await _headers(authRequired: true),
        )
        .timeout(_requestTimeout);
    debugPrint(
      'ORDER_DETAIL($deliveryId): ${response.statusCode} | BODY: ${response.body}',
    );
    return DeliveryDetailDto.fromJson(_decodeObject(response));
  }

  /// 7. POST /api/delivery/orders/{deliveryId}/{action} (authRequired: true)
  Future<DeliveryActionResponse> performOrderAction({
    required String deliveryId,
    required DeliveryAction action,
    DeliveryActionRequest request = const DeliveryActionRequest(),
  }) async {
    final payload = request.toJson();
    final response = await _httpClient
        .post(
          _uri('/api/delivery/orders/$deliveryId/${action.apiPath}'),
          headers: await _headers(authRequired: true),
          body: payload.isEmpty ? null : jsonEncode(payload),
        )
        .timeout(_requestTimeout);
    debugPrint(
      'ORDER_ACTION($deliveryId/${action.apiPath}): ${response.statusCode} | BODY: ${response.body}',
    );
    return DeliveryActionResponse.fromJson(_decodeObject(response));
  }

  /// 8. POST /api/delivery/location (authRequired: true)
  Future<LocationUpdateResponse> updateLocation({
    required double latitude,
    required double longitude,
  }) async {
    final response = await _httpClient
        .post(
          _uri('/api/delivery/location'),
          headers: await _headers(authRequired: true),
          body: jsonEncode({
            'latitude': latitude,
            'longitude': longitude,
          }),
        )
        .timeout(_requestTimeout);
    return LocationUpdateResponse.fromJson(_decodeObject(response));
  }

  /// 9. POST /api/delivery/push-tokens (authRequired: true)
  Future<bool> registerPushToken(PushTokenRequest request) async {
    final response = await _httpClient
        .post(
          _uri('/api/delivery/push-tokens'),
          headers: await _headers(authRequired: true),
          body: jsonEncode(request.toJson()),
        )
        .timeout(_requestTimeout);
    final data = _decodeObject(response);
    return (data['ok'] as bool?) ?? true;
  }
}

final httpClientProvider = Provider<http.Client>((ref) => http.Client());

final deliveryApiClientProvider = Provider<DeliveryApiClient>((ref) {
  final config = ref.watch(appConfigProvider);
  return DeliveryApiClient(
    baseUrl: config.apiBaseUrl,
    tokenStorage: ref.watch(tokenStorageProvider),
    httpClient: ref.watch(httpClientProvider),
  );
});
