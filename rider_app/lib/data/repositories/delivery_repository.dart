import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rider_app/core/config/app_config.dart';
import 'package:rider_app/core/network/delivery_api_client.dart';
import 'package:rider_app/core/network/delivery_api_exception.dart';
import 'package:rider_app/core/services/push_token_service.dart';
import 'package:rider_app/core/storage/secure_token_storage.dart';
import 'package:rider_app/data/models/delivery_api_models.dart';
import 'package:rider_app/data/models/order.dart';
import 'package:rider_app/data/models/rider.dart';

class AuthenticatedSessionData {
  const AuthenticatedSessionData({
    required this.accessToken,
    required this.expiresIn,
    required this.rider,
  });

  final String accessToken;
  final int expiresIn;
  final RiderProfile rider;
}

class DeliveryOrdersSnapshot {
  const DeliveryOrdersSnapshot({
    required this.heldOrders,
    required this.historyOrders,
  });

  final List<Order> heldOrders;
  final List<Order> historyOrders;
}

/// Repository bridging DeliveryApiClient + FlutterSecureStorage with app domain models.
class DeliveryRepository {
  const DeliveryRepository({
    required this.apiClient,
    required this.tokenStorage,
    required this.config,
    required this.pushRegistrationService,
  });

  final DeliveryApiClient apiClient;
  final TokenStorage tokenStorage;
  final AppConfig config;
  final PushRegistrationService pushRegistrationService;

  Future<String?> getStoredAccessToken() => tokenStorage.readAccessToken();

  /// POST /api/delivery/auth/verify-otp -> store accessToken in FlutterSecureStorage
  Future<AuthenticatedSessionData> verifyOtpAndPersistSession(
    String idToken,
  ) async {
    final res = await apiClient.verifyOtp(idToken: idToken);
    await tokenStorage.writeAccessToken(res.accessToken);
    return AuthenticatedSessionData(
      accessToken: res.accessToken,
      expiresIn: res.expiresIn,
      rider: RiderProfile.fromAuthRider(res.rider),
    );
  }

  /// POST /api/delivery/auth/logout -> delete stored accessToken from FlutterSecureStorage
  Future<void> logout() async {
    try {
      final token = await tokenStorage.readAccessToken();
      if (token != null && token.isNotEmpty) {
        await apiClient.logout();
      }
    } on DeliveryApiException catch (e) {
      if (!e.isUnauthorized) {
        rethrow;
      }
    } finally {
      await tokenStorage.deleteAccessToken();
    }
  }

  /// GET /api/delivery/profile
  Future<RiderProfile> fetchProfile() async {
    try {
      final dto = await apiClient.getProfile();
      return RiderProfile.fromApiProfile(dto);
    } on DeliveryApiException catch (e) {
      if (e.isUnauthorized) {
        await tokenStorage.deleteAccessToken();
      }
      rethrow;
    }
  }

  /// PATCH /api/delivery/status
  Future<DeliveryPartnerStatus> updateAvailabilityStatus(
    DeliveryPartnerStatus status,
  ) async {
    try {
      final res = await apiClient.updateStatus(status);
      return res.status;
    } on DeliveryApiException catch (e) {
      if (e.isUnauthorized) {
        await tokenStorage.deleteAccessToken();
      }
      rethrow;
    }
  }

  /// GET /api/delivery/orders
  Future<DeliveryOrdersSnapshot> fetchOrders({
    List<Order> existingHeld = const [],
    List<Order> existingHistory = const [],
  }) async {
    try {
      final summaries = await apiClient.listOrders();
      final existingById = <String, Order>{
        for (final o in existingHeld) o.id: o,
        for (final o in existingHistory) o.id: o,
      };

      final held = <Order>[];
      final history = <Order>[];
      var slotCounter = 1;
      var seqCounter = 1;

      for (final dto in summaries) {
        final existing = existingById[dto.id];
        final isTerminal = dto.status == DeliveryStatus.delivered ||
            dto.status == DeliveryStatus.failed ||
            dto.status == DeliveryStatus.cancelled;
        final isPickedStage = dto.status == DeliveryStatus.pickedUp ||
            dto.status == DeliveryStatus.outForDelivery;
        final order = Order.fromDeliverySummary(
          dto,
          config: config,
          slot: isTerminal ? null : (existing?.riderSlot ?? slotCounter++),
          deliverySeq: isPickedStage
              ? (existing?.deliverySeq ?? seqCounter++)
              : null,
          existing: existing,
        );
        if (order.isTerminal) {
          history.add(order);
        } else {
          held.add(order);
        }
      }

      return DeliveryOrdersSnapshot(
        heldOrders: held,
        historyOrders: history,
      );
    } on DeliveryApiException catch (e) {
      if (e.isUnauthorized) {
        await tokenStorage.deleteAccessToken();
      }
      rethrow;
    }
  }

  /// GET /api/delivery/orders/{deliveryId}
  Future<Order> fetchOrderDetail(String deliveryId, {Order? existing}) async {
    try {
      final detail = await apiClient.getOrderDetail(deliveryId);
      if (existing != null) {
        return existing.mergeDeliveryDetail(detail, config: config);
      }
      return Order.fromDeliverySummary(
        DeliverySummaryDto(
          id: detail.id,
          orderId: detail.orderId,
          restaurantId: '',
          status: detail.status,
          estimatedMinutes: detail.estimatedMinutes,
          distanceKm: detail.distanceKm,
          assignedAt: detail.assignedAt,
          requiresOtp: detail.requiresOtp,
          rawOrder: detail.rawOrder,
        ),
        config: config,
      ).mergeDeliveryDetail(detail, config: config);
    } on DeliveryApiException catch (e) {
      if (e.isUnauthorized) {
        await tokenStorage.deleteAccessToken();
      }
      rethrow;
    }
  }

  /// POST /api/delivery/orders/{deliveryId}/{action}
  Future<DeliveryActionResponse> executeOrderAction({
    required String deliveryId,
    required DeliveryAction action,
    DeliveryActionRequest request = const DeliveryActionRequest(),
  }) async {
    try {
      return await apiClient.performOrderAction(
        deliveryId: deliveryId,
        action: action,
        request: request,
      );
    } on DeliveryApiException catch (e) {
      if (e.isUnauthorized) {
        await tokenStorage.deleteAccessToken();
      }
      rethrow;
    }
  }

  /// POST /api/delivery/location
  Future<LocationUpdateResponse> updateLocation({
    required double latitude,
    required double longitude,
  }) async {
    try {
      return await apiClient.updateLocation(
        latitude: latitude,
        longitude: longitude,
      );
    } on DeliveryApiException catch (e) {
      if (e.isUnauthorized) {
        await tokenStorage.deleteAccessToken();
      }
      rethrow;
    }
  }

  /// POST /api/delivery/push-tokens
  Future<bool> registerPushTokenIfAvailable({String locale = 'en-IN'}) async {
    final payload = await pushRegistrationService.buildRequest(locale: locale);
    if (payload == null) return false;
    try {
      return await apiClient.registerPushToken(payload);
    } on DeliveryApiException catch (e) {
      if (e.isUnauthorized) {
        await tokenStorage.deleteAccessToken();
      }
      rethrow;
    }
  }
}

final deliveryRepositoryProvider = Provider<DeliveryRepository>((ref) {
  return DeliveryRepository(
    apiClient: ref.watch(deliveryApiClientProvider),
    tokenStorage: ref.watch(tokenStorageProvider),
    config: ref.watch(appConfigProvider),
    pushRegistrationService: ref.watch(pushRegistrationServiceProvider),
  );
});
