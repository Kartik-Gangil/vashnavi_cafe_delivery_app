// Models and enums matching delivery-app-api.json v1.0.0

enum DeliveryPartnerStatus {
  available('AVAILABLE'),
  busy('BUSY'),
  offline('OFFLINE'),
  suspended('SUSPENDED');

  const DeliveryPartnerStatus(this.apiValue);
  final String apiValue;

  static DeliveryPartnerStatus fromApi(String? value) {
    switch (value?.toUpperCase()) {
      case 'AVAILABLE':
        return DeliveryPartnerStatus.available;
      case 'BUSY':
        return DeliveryPartnerStatus.busy;
      case 'SUSPENDED':
        return DeliveryPartnerStatus.suspended;
      case 'OFFLINE':
      default:
        return DeliveryPartnerStatus.offline;
    }
  }
}

enum DeliveryStatus {
  unassigned('UNASSIGNED'),
  assigned('ASSIGNED'),
  accepted('ACCEPTED'),
  pickedUp('PICKED_UP'),
  outForDelivery('OUT_FOR_DELIVERY'),
  delivered('DELIVERED'),
  failed('FAILED'),
  cancelled('CANCELLED');

  const DeliveryStatus(this.apiValue);
  final String apiValue;

  static DeliveryStatus fromApi(
    String? value, {
    DeliveryStatus fallback = DeliveryStatus.assigned,
  }) {
    final normalized = value?.trim().toUpperCase().replaceAll('-', '_');
    switch (normalized) {
      case 'UNASSIGNED':
        return DeliveryStatus.unassigned;
      case 'ASSIGNED':
        return DeliveryStatus.assigned;
      case 'ACCEPTED':
        return DeliveryStatus.accepted;
      case 'PICKED_UP':
        return DeliveryStatus.pickedUp;
      case 'OUT_FOR_DELIVERY':
        return DeliveryStatus.outForDelivery;
      case 'DELIVERED':
        return DeliveryStatus.delivered;
      case 'FAILED':
        return DeliveryStatus.failed;
      case 'CANCELLED':
        return DeliveryStatus.cancelled;
      default:
        return fallback;
    }
  }
}

enum DeliveryAction {
  accept('accept'),
  pickup('pickup'),
  outForDelivery('out-for-delivery'),
  deliver('deliver'),
  fail('fail');

  const DeliveryAction(this.apiPath);
  final String apiPath;
}

class DeliveryAuthRiderDto {
  const DeliveryAuthRiderDto({
    required this.id,
    required this.restaurantId,
    required this.phone,
    required this.name,
    required this.status,
    required this.isVerified,
  });

  final String id;
  final String restaurantId;
  final String phone;
  final String name;
  final DeliveryPartnerStatus status;
  final bool isVerified;

  factory DeliveryAuthRiderDto.fromJson(Map<String, dynamic> json) {
    final map = _unwrapEnvelopeKeys(json, const ['rider', 'partner', 'profile', 'data']);
    return DeliveryAuthRiderDto(
      id: _parseString(map['id']) ?? '',
      restaurantId: _parseString(map['restaurantId']) ?? '',
      phone: _parseString(map['phone']) ?? '',
      name: _parseString(map['name']) ?? '',
      status: DeliveryPartnerStatus.fromApi(_parseString(map['status'])),
      isVerified: _parseBool(map['isVerified']) ?? false,
    );
  }
}

class VerifyOtpResponse {
  const VerifyOtpResponse({
    required this.accessToken,
    required this.expiresIn,
    required this.rider,
  });

  final String accessToken;
  final int expiresIn;
  final DeliveryAuthRiderDto rider;

  factory VerifyOtpResponse.fromJson(Map<String, dynamic> json) {
    final root = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    final riderMap = root['rider'] is Map<String, dynamic>
        ? root['rider'] as Map<String, dynamic>
        : (json['rider'] is Map<String, dynamic>
            ? json['rider'] as Map<String, dynamic>
            : <String, dynamic>{});
    return VerifyOtpResponse(
      accessToken: _parseString(root['accessToken']) ??
          _parseString(json['accessToken']) ??
          '',
      expiresIn: _parseInt(root['expiresIn']) ??
          _parseInt(json['expiresIn']) ??
          2592000,
      rider: DeliveryAuthRiderDto.fromJson(riderMap),
    );
  }
}

class DeliveryPartnerProfileDto {
  const DeliveryPartnerProfileDto({
    required this.id,
    required this.restaurantId,
    required this.phone,
    required this.name,
    this.photoUrl,
    this.vehicleType,
    this.vehicleNumber,
    required this.status,
    required this.isVerified,
    required this.isActive,
    this.lastLatitude,
    this.lastLongitude,
    this.lastLocationAt,
  });

  final String id;
  final String restaurantId;
  final String phone;
  final String name;
  final String? photoUrl;
  final String? vehicleType;
  final String? vehicleNumber;
  final DeliveryPartnerStatus status;
  final bool isVerified;
  final bool isActive;
  final double? lastLatitude;
  final double? lastLongitude;
  final DateTime? lastLocationAt;

  factory DeliveryPartnerProfileDto.fromJson(Map<String, dynamic> json) {
    final map = _unwrapEnvelopeKeys(json, const ['rider', 'partner', 'profile', 'data']);
    return DeliveryPartnerProfileDto(
      id: _parseString(map['id']) ?? '',
      restaurantId: _parseString(map['restaurantId']) ?? '',
      phone: _parseString(map['phone']) ?? '',
      name: _parseString(map['name']) ?? '',
      photoUrl: _parseString(map['photoUrl']),
      vehicleType: _parseString(map['vehicleType']),
      vehicleNumber: _parseString(map['vehicleNumber']),
      status: DeliveryPartnerStatus.fromApi(_parseString(map['status'])),
      isVerified: _parseBool(map['isVerified']) ?? false,
      isActive: _parseBool(map['isActive']) ?? true,
      lastLatitude: _parseDouble(map['lastLatitude']),
      lastLongitude: _parseDouble(map['lastLongitude']),
      lastLocationAt: _parseDate(map['lastLocationAt']),
    );
  }
}

class StatusUpdateResponse {
  const StatusUpdateResponse({
    required this.id,
    required this.status,
  });

  final String id;
  final DeliveryPartnerStatus status;

  factory StatusUpdateResponse.fromJson(Map<String, dynamic> json) {
    final map = _unwrapDeliveryEnvelope(json, extraKey: 'rider');
    return StatusUpdateResponse(
      id: (map['id'] as String?) ?? (json['id'] as String?) ?? '',
      status: DeliveryPartnerStatus.fromApi(
        (map['status'] as String?) ?? (json['status'] as String?),
      ),
    );
  }
}

class DeliverySummaryDto {
  const DeliverySummaryDto({
    required this.id,
    required this.orderId,
    required this.restaurantId,
    required this.status,
    this.estimatedMinutes,
    this.distanceKm,
    this.assignedAt,
    this.requiresOtp = false,
    this.rawOrder,
  });

  final String id;
  final String orderId;
  final String restaurantId;
  final DeliveryStatus status;
  final int? estimatedMinutes;
  final double? distanceKm;
  final DateTime? assignedAt;
  /// Mapped from `requiresOtp` or `deliveryOtpHash != null`; raw hash is never stored.
  final bool requiresOtp;
  final Map<String, dynamic>? rawOrder;

  factory DeliverySummaryDto.fromJson(Map<String, dynamic> json) {
    final map = _unwrapDeliveryEnvelope(json);
    return DeliverySummaryDto(
      id: (map['id'] as String?) ?? '',
      orderId: (map['orderId'] as String?) ?? '',
      restaurantId: (map['restaurantId'] as String?) ?? '',
      status: DeliveryStatus.fromApi(map['status'] as String?),
      estimatedMinutes: _parseInt(map['estimatedMinutes']),
      distanceKm: _parseDouble(map['distanceKm']),
      assignedAt: _parseDate(map['assignedAt']),
      requiresOtp: _parseRequiresOtp(map),
      rawOrder: _mergeOrderPayload(map),
    );
  }
}

class DeliveryDetailDto {
  const DeliveryDetailDto({
    required this.id,
    required this.orderId,
    required this.status,
    this.assignedAt,
    this.acceptedAt,
    this.pickedUpAt,
    this.outForDeliveryAt,
    this.deliveredAt,
    this.failedAt,
    this.failureReason,
    this.estimatedMinutes,
    this.distanceKm,
    this.requiresOtp = false,
    this.rawOrder,
  });

  final String id;
  final String orderId;
  final DeliveryStatus status;
  final DateTime? assignedAt;
  final DateTime? acceptedAt;
  final DateTime? pickedUpAt;
  final DateTime? outForDeliveryAt;
  final DateTime? deliveredAt;
  final DateTime? failedAt;
  final String? failureReason;
  final int? estimatedMinutes;
  final double? distanceKm;
  /// Mapped from `requiresOtp` or `deliveryOtpHash != null`; raw hash is never stored.
  final bool requiresOtp;
  final Map<String, dynamic>? rawOrder;

  factory DeliveryDetailDto.fromJson(Map<String, dynamic> json) {
    final map = _unwrapDeliveryEnvelope(json);
    return DeliveryDetailDto(
      id: (map['id'] as String?) ?? '',
      orderId: (map['orderId'] as String?) ?? '',
      status: DeliveryStatus.fromApi(map['status'] as String?),
      assignedAt: _parseDate(map['assignedAt']),
      acceptedAt: _parseDate(map['acceptedAt']),
      pickedUpAt: _parseDate(map['pickedUpAt']),
      outForDeliveryAt: _parseDate(map['outForDeliveryAt']),
      deliveredAt: _parseDate(map['deliveredAt']),
      failedAt: _parseDate(map['failedAt']),
      failureReason: map['failureReason'] as String?,
      estimatedMinutes: _parseInt(map['estimatedMinutes']),
      distanceKm: _parseDouble(map['distanceKm']),
      requiresOtp: _parseRequiresOtp(map),
      rawOrder: _mergeOrderPayload(map),
    );
  }
}

class DeliveryActionRequest {
  const DeliveryActionRequest({
    this.otp,
    this.codCollected,
    this.reason,
    this.note,
    this.latitude,
    this.longitude,
  });

  final String? otp;
  final bool? codCollected;
  final String? reason;
  final String? note;
  final double? latitude;
  final double? longitude;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (otp != null) map['otp'] = otp;
    if (codCollected != null) map['codCollected'] = codCollected;
    if (reason != null) map['reason'] = reason;
    if (note != null && note!.isNotEmpty) map['note'] = note;
    if (latitude != null) map['latitude'] = latitude;
    if (longitude != null) map['longitude'] = longitude;
    return map;
  }
}

class DeliveryActionResponse {
  const DeliveryActionResponse({
    required this.id,
    required this.status,
    this.hasExplicitStatus = true,
    this.acceptedAt,
    this.pickedUpAt,
    this.outForDeliveryAt,
    this.deliveredAt,
    this.failedAt,
    this.failureReason,
  });

  final String id;
  final DeliveryStatus status;
  final bool hasExplicitStatus;
  final DateTime? acceptedAt;
  final DateTime? pickedUpAt;
  final DateTime? outForDeliveryAt;
  final DateTime? deliveredAt;
  final DateTime? failedAt;
  final String? failureReason;

  factory DeliveryActionResponse.fromJson(Map<String, dynamic> json) {
    final map = _unwrapDeliveryEnvelope(json);
    final rawStatus = map['status'] as String?;
    return DeliveryActionResponse(
      id: (map['id'] as String?) ?? '',
      status: DeliveryStatus.fromApi(rawStatus),
      hasExplicitStatus: rawStatus != null && rawStatus.trim().isNotEmpty,
      acceptedAt: _parseDate(map['acceptedAt']),
      pickedUpAt: _parseDate(map['pickedUpAt']),
      outForDeliveryAt: _parseDate(map['outForDeliveryAt']),
      deliveredAt: _parseDate(map['deliveredAt']),
      failedAt: _parseDate(map['failedAt']),
      failureReason: map['failureReason'] as String?,
    );
  }
}

class LocationUpdateResponse {
  const LocationUpdateResponse({
    required this.ok,
    required this.latitude,
    required this.longitude,
  });

  final bool ok;
  final double latitude;
  final double longitude;

  factory LocationUpdateResponse.fromJson(Map<String, dynamic> json) {
    return LocationUpdateResponse(
      ok: (json['ok'] as bool?) ?? false,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
    );
  }
}

class PushTokenRequest {
  const PushTokenRequest({
    required this.deviceId,
    required this.expoPushToken,
    required this.platform,
    required this.appVersion,
    this.locale = 'en-IN',
  });

  final String deviceId;
  final String expoPushToken;
  final String platform;
  final String appVersion;
  final String locale;

  Map<String, dynamic> toJson() => {
        'deviceId': deviceId,
        'expoPushToken': expoPushToken,
        'platform': platform,
        'appVersion': appVersion,
        'locale': locale,
      };
}

DateTime? _parseDate(dynamic value) {
  if (value is String && value.isNotEmpty) {
    return DateTime.tryParse(value)?.toUtc();
  }
  return null;
}

double? _parseDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}

int? _parseInt(dynamic value) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

String? _parseString(dynamic value) {
  if (value == null) return null;
  final str = value.toString().trim();
  return str.isEmpty ? null : str;
}

bool? _parseBool(dynamic value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final norm = value.trim().toLowerCase();
    if (norm == 'true' || norm == '1') return true;
    if (norm == 'false' || norm == '0') return false;
  }
  return null;
}

bool _parseRequiresOtp(Map<String, dynamic> map) {
  final explicit = _parseBool(map['requiresOtp']);
  if (explicit != null) return explicit;
  return map['deliveryOtpHash'] != null;
}

Map<String, dynamic> _unwrapEnvelopeKeys(
  Map<String, dynamic> json,
  List<String> keys,
) {
  for (final key in keys) {
    final inner = json[key];
    if (inner is Map<String, dynamic>) {
      return inner;
    }
  }
  return json;
}

Map<String, dynamic> _unwrapDeliveryEnvelope(
  Map<String, dynamic> json, {
  String extraKey = 'delivery',
}) {
  final inner = json[extraKey] ?? json['data'];
  if (inner is Map<String, dynamic>) {
    return inner;
  }
  return json;
}

Map<String, dynamic>? _mergeOrderPayload(Map<String, dynamic> json) {
  final rawOrder = json['order'];
  final merged = rawOrder is Map<String, dynamic>
      ? Map<String, dynamic>.from(rawOrder)
      : <String, dynamic>{};

  const fallbackKeys = [
    'orderNumber',
    'invoiceNumber',
    'customerName',
    'customerPhone',
    'customerAddress',
    'deliveryAddress',
    'locality',
    'customer',
    'address',
    'restaurant',
    'items',
    'orderItems',
    'lines',
    'payments',
    'paymentMethod',
    'paymentType',
    'paymentMode',
    'subtotal',
    'taxTotal',
    'discountTotal',
    'deliveryFee',
    'deliveryCharge',
    'grandTotal',
    'totalAmount',
    'codAmount',
    'note',
    'distanceKm',
    'estimatedMinutes',
  ];

  for (final key in fallbackKeys) {
    if (!merged.containsKey(key) && json.containsKey(key)) {
      merged[key] = json[key];
    }
  }
  return merged.isEmpty ? null : merged;
}
