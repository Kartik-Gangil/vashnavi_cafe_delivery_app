import 'package:rider_app/core/config/app_config.dart';
import 'package:rider_app/data/models/delivery_api_models.dart';

// @req FR-FLOW-08 @req FR-ASSIGN-09 @req FR-EARN-06 @req FR-STACK-08
enum OrderStatus {
  newOrder,
  pendingAssignment,
  assigned,
  accepted,
  reachedRestaurant,
  pickedUp,
  reachedCustomer,
  delivered,
  cancelled,
  failed,
}

enum PaymentType { online, cod }

enum RejectReasonCode {
  tooFar('Too far'),
  vehicleIssue('Vehicle issue'),
  notAvailable('Not available'),
  other('Other');

  const RejectReasonCode(this.label);
  final String label;
}

enum CancelReasonCode {
  vehicleBreakdown('Vehicle breakdown'),
  accidentOrEmergency('Accident or emergency'),
  customerUnreachable('Customer unreachable'),
  cannotFindAddress('Cannot find address'),
  foodIssue('Food issue'),
  other('Other');

  const CancelReasonCode(this.label);
  final String label;
}

enum CancelRequestStatus { pending, approved, rejected, withdrawn }

class OrderItem {
  const OrderItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unitPrice,
    this.variantName,
    this.modifiers = const [],
    this.lineNote,
  });

  final String id;
  final String name;
  final int quantity;
  final double unitPrice;
  final String? variantName;
  final List<String> modifiers;
  final String? lineNote;

  String get displayName {
    if (variantName != null && variantName!.trim().isNotEmpty) {
      return '$name (${variantName!.trim()})';
    }
    return name;
  }

  double get lineTotal => quantity * unitPrice;
}

class EarningsBreakdown {
  const EarningsBreakdown({
    required this.baseFare,
    required this.distancePay,
    this.adjustment = 0.0,
    this.adjustmentReason,
  });

  final double baseFare;
  final double distancePay;
  final double adjustment;
  final String? adjustmentReason;

  double get total => baseFare + distancePay + adjustment;
}

class RiderCancelRequest {
  const RiderCancelRequest({
    required this.id,
    required this.reason,
    this.note,
    required this.status,
    required this.createdAt,
    this.adminNote,
  });

  final String id;
  final CancelReasonCode reason;
  final String? note;
  final CancelRequestStatus status;
  final DateTime createdAt;
  final String? adminNote;
}

class Order {
  const Order({
    required this.id,
    required this.displayNumber,
    required this.status,
    required this.customerName,
    required this.locality,
    required this.deliveryAddress,
    required this.items,
    required this.subtotal,
    required this.deliveryCharge,
    required this.totalAmount,
    required this.paymentType,
    this.codAmount = 0.0,
    required this.pickupDistanceKm,
    required this.pickupEtaMin,
    required this.dropDistanceKm,
    required this.dropEtaMin,
    required this.earnings,
    required this.createdAt,
    this.orderId,
    this.restaurantId,
    this.apiStatus,
    this.customerPhone,
    this.taxTotal = 0.0,
    this.discountTotal = 0.0,
    this.orderNote,
    this.restaurantName,
    this.restaurantAddress,
    this.restaurantPhone,
    this.assignedAt,
    this.acceptedAt,
    this.reachedRestaurantAt,
    this.pickedUpAt,
    this.outForDeliveryAt,
    this.reachedCustomerAt,
    this.deliveredAt,
    this.cancelledAt,
    this.failedAt,
    this.riderSlot,
    this.deliverySeq,
    this.cashCollected = false,
    this.otpFailedAttempts = 0,
    this.otpResendCount = 0,
    this.otpLocked = false,
    this.requiresOtp = false,
    this.pendingSync = false,
    this.cancelRequest,
    this.cancelOrFailReason,
  });

  /// Primary identifier (OrderDelivery.id when synced from API).
  final String id;
  final String? orderId;
  final String? restaurantId;
  final DeliveryStatus? apiStatus;
  final String displayNumber;
  final OrderStatus status;
  final String customerName;
  final String? customerPhone;
  final String locality;
  final String deliveryAddress;
  final List<OrderItem> items;
  final double subtotal;
  final double taxTotal;
  final double discountTotal;
  final double deliveryCharge;
  final double totalAmount;
  final PaymentType paymentType;
  final double codAmount;
  final String? orderNote;
  final String? restaurantName;
  final String? restaurantAddress;
  final String? restaurantPhone;
  final double pickupDistanceKm;
  final int pickupEtaMin;
  final double dropDistanceKm;
  final int dropEtaMin;
  final EarningsBreakdown earnings;
  final DateTime createdAt;
  final DateTime? assignedAt;
  final DateTime? acceptedAt;
  final DateTime? reachedRestaurantAt;
  final DateTime? pickedUpAt;
  final DateTime? outForDeliveryAt;
  final DateTime? reachedCustomerAt;
  final DateTime? deliveredAt;
  final DateTime? cancelledAt;
  final DateTime? failedAt;
  final int? riderSlot;
  final int? deliverySeq;
  final bool cashCollected;
  final int otpFailedAttempts;
  final int otpResendCount;
  final bool otpLocked;
  final bool requiresOtp;
  final bool pendingSync;
  final RiderCancelRequest? cancelRequest;
  final String? cancelOrFailReason;

  bool get isNonTerminal =>
      status == OrderStatus.assigned ||
      status == OrderStatus.accepted ||
      status == OrderStatus.reachedRestaurant ||
      status == OrderStatus.pickedUp ||
      status == OrderStatus.reachedCustomer;

  bool get isTerminal =>
      status == OrderStatus.delivered ||
      status == OrderStatus.cancelled ||
      status == OrderStatus.failed;

  bool get hasPendingCancelRequest =>
      cancelRequest?.status == CancelRequestStatus.pending;

  int get deliveryDurationMin {
    if (pickedUpAt == null || deliveredAt == null) {
      return dropEtaMin;
    }
    return deliveredAt!.difference(pickedUpAt!).inMinutes.clamp(1, 240);
  }

  static OrderStatus mapDeliveryStatus(
    DeliveryStatus status, {
    OrderStatus? existingStatus,
  }) {
    switch (status) {
      case DeliveryStatus.unassigned:
        return OrderStatus.pendingAssignment;
      case DeliveryStatus.assigned:
        return OrderStatus.assigned;
      case DeliveryStatus.accepted:
        if (existingStatus == OrderStatus.reachedRestaurant) {
          return OrderStatus.reachedRestaurant;
        }
        return OrderStatus.accepted;
      case DeliveryStatus.pickedUp:
        return OrderStatus.pickedUp;
      case DeliveryStatus.outForDelivery:
        if (existingStatus == OrderStatus.reachedCustomer) {
          return OrderStatus.reachedCustomer;
        }
        return OrderStatus.pickedUp;
      case DeliveryStatus.delivered:
        return OrderStatus.delivered;
      case DeliveryStatus.failed:
        return OrderStatus.failed;
      case DeliveryStatus.cancelled:
        return OrderStatus.cancelled;
    }
  }

  factory Order.fromDeliverySummary(
    DeliverySummaryDto dto, {
    required AppConfig config,
    int? slot,
    int? deliverySeq,
    Order? existing,
  }) {
    final raw = dto.rawOrder;
    final parsedMeta = _extractOrderMetadata(
      raw,
      fallbackOrderId: dto.orderId,
      fallbackDistanceKm: dto.distanceKm,
      fallbackEtaMin: dto.estimatedMinutes,
      config: config,
      existing: existing,
    );
    final mappedStatus = mapDeliveryStatus(
      dto.status,
      existingStatus: existing?.status,
    );
    final assigned = dto.assignedAt ?? existing?.assignedAt ?? DateTime.now().toUtc();
    return Order(
      id: dto.id,
      orderId: dto.orderId.isNotEmpty ? dto.orderId : existing?.orderId,
      restaurantId:
          dto.restaurantId.isNotEmpty ? dto.restaurantId : existing?.restaurantId,
      apiStatus: dto.status,
      displayNumber: parsedMeta.displayNumber,
      status: mappedStatus,
      customerName: parsedMeta.customerName,
      customerPhone: parsedMeta.customerPhone,
      locality: parsedMeta.locality,
      deliveryAddress: parsedMeta.deliveryAddress,
      items: parsedMeta.items,
      subtotal: parsedMeta.subtotal,
      taxTotal: parsedMeta.taxTotal,
      discountTotal: parsedMeta.discountTotal,
      deliveryCharge: parsedMeta.deliveryCharge,
      totalAmount: parsedMeta.totalAmount,
      paymentType: parsedMeta.paymentType,
      codAmount: parsedMeta.codAmount,
      orderNote: parsedMeta.orderNote,
      restaurantName: parsedMeta.restaurantName,
      restaurantAddress: parsedMeta.restaurantAddress,
      restaurantPhone: parsedMeta.restaurantPhone,
      pickupDistanceKm: parsedMeta.distanceKm,
      pickupEtaMin: parsedMeta.etaMin,
      dropDistanceKm: parsedMeta.distanceKm,
      dropEtaMin: parsedMeta.etaMin,
      earnings: parsedMeta.earnings,
      createdAt: existing?.createdAt ?? assigned,
      assignedAt: assigned,
      acceptedAt: existing?.acceptedAt,
      reachedRestaurantAt: existing?.reachedRestaurantAt,
      pickedUpAt: existing?.pickedUpAt,
      outForDeliveryAt: existing?.outForDeliveryAt,
      reachedCustomerAt: existing?.reachedCustomerAt,
      deliveredAt: existing?.deliveredAt,
      cancelledAt: existing?.cancelledAt,
      failedAt: existing?.failedAt,
      riderSlot: slot ?? existing?.riderSlot,
      deliverySeq: deliverySeq ?? existing?.deliverySeq,
      cashCollected: existing?.cashCollected ?? false,
      otpFailedAttempts: existing?.otpFailedAttempts ?? 0,
      otpResendCount: existing?.otpResendCount ?? 0,
      otpLocked: existing?.otpLocked ?? false,
      requiresOtp: dto.requiresOtp || (existing?.requiresOtp ?? false),
      pendingSync: existing?.pendingSync ?? false,
      cancelRequest: existing?.cancelRequest,
      cancelOrFailReason: existing?.cancelOrFailReason,
    );
  }

  Order mergeDeliveryDetail(
    DeliveryDetailDto detail, {
    required AppConfig config,
  }) {
    final parsedMeta = _extractOrderMetadata(
      detail.rawOrder,
      fallbackOrderId: detail.orderId,
      fallbackDistanceKm: detail.distanceKm,
      fallbackEtaMin: detail.estimatedMinutes,
      config: config,
      existing: this,
    );
    return copyWith(
      orderId: detail.orderId.isNotEmpty ? detail.orderId : orderId,
      apiStatus: detail.status,
      status: mapDeliveryStatus(detail.status, existingStatus: status),
      displayNumber: parsedMeta.displayNumber,
      customerName: parsedMeta.customerName,
      customerPhone: parsedMeta.customerPhone,
      locality: parsedMeta.locality,
      deliveryAddress: parsedMeta.deliveryAddress,
      items: parsedMeta.items,
      subtotal: parsedMeta.subtotal,
      taxTotal: parsedMeta.taxTotal,
      discountTotal: parsedMeta.discountTotal,
      deliveryCharge: parsedMeta.deliveryCharge,
      totalAmount: parsedMeta.totalAmount,
      paymentType: parsedMeta.paymentType,
      codAmount: parsedMeta.codAmount,
      orderNote: parsedMeta.orderNote,
      restaurantName: parsedMeta.restaurantName,
      restaurantAddress: parsedMeta.restaurantAddress,
      restaurantPhone: parsedMeta.restaurantPhone,
      pickupDistanceKm: parsedMeta.distanceKm,
      pickupEtaMin: parsedMeta.etaMin,
      dropDistanceKm: parsedMeta.distanceKm,
      dropEtaMin: parsedMeta.etaMin,
      earnings: parsedMeta.earnings,
      assignedAt: detail.assignedAt ?? assignedAt,
      acceptedAt: detail.acceptedAt ?? acceptedAt,
      pickedUpAt: detail.pickedUpAt ?? pickedUpAt,
      outForDeliveryAt: detail.outForDeliveryAt ?? outForDeliveryAt,
      deliveredAt: detail.deliveredAt ?? deliveredAt,
      failedAt: detail.failedAt ?? failedAt,
      cancelOrFailReason: detail.failureReason ?? cancelOrFailReason,
      requiresOtp: detail.requiresOtp,
    );
  }

  Order applyActionResponse(DeliveryActionResponse response) {
    final mapped = mapDeliveryStatus(
      response.status,
      existingStatus: status,
    );
    return copyWith(
      apiStatus: response.status,
      status: mapped,
      acceptedAt: response.acceptedAt ?? acceptedAt,
      pickedUpAt: response.pickedUpAt ?? pickedUpAt,
      outForDeliveryAt: response.outForDeliveryAt ?? outForDeliveryAt,
      deliveredAt: response.deliveredAt ?? deliveredAt,
      failedAt: response.failedAt ?? failedAt,
      cancelOrFailReason: response.failureReason ?? cancelOrFailReason,
      pendingSync: false,
    );
  }

  Order copyWith({
    String? orderId,
    String? restaurantId,
    DeliveryStatus? apiStatus,
    String? displayNumber,
    OrderStatus? status,
    String? customerName,
    String? customerPhone,
    String? locality,
    String? deliveryAddress,
    List<OrderItem>? items,
    double? subtotal,
    double? taxTotal,
    double? discountTotal,
    double? deliveryCharge,
    double? totalAmount,
    PaymentType? paymentType,
    double? codAmount,
    String? orderNote,
    String? restaurantName,
    String? restaurantAddress,
    String? restaurantPhone,
    double? pickupDistanceKm,
    int? pickupEtaMin,
    double? dropDistanceKm,
    int? dropEtaMin,
    EarningsBreakdown? earnings,
    DateTime? assignedAt,
    DateTime? acceptedAt,
    DateTime? reachedRestaurantAt,
    DateTime? pickedUpAt,
    DateTime? outForDeliveryAt,
    DateTime? reachedCustomerAt,
    DateTime? deliveredAt,
    DateTime? cancelledAt,
    DateTime? failedAt,
    int? riderSlot,
    int? deliverySeq,
    bool clearDeliverySeq = false,
    bool? cashCollected,
    int? otpFailedAttempts,
    int? otpResendCount,
    bool? otpLocked,
    bool? requiresOtp,
    bool? pendingSync,
    RiderCancelRequest? cancelRequest,
    bool clearCancelRequest = false,
    String? cancelOrFailReason,
  }) {
    return Order(
      id: id,
      orderId: orderId ?? this.orderId,
      restaurantId: restaurantId ?? this.restaurantId,
      apiStatus: apiStatus ?? this.apiStatus,
      displayNumber: displayNumber ?? this.displayNumber,
      status: status ?? this.status,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      locality: locality ?? this.locality,
      deliveryAddress: deliveryAddress ?? this.deliveryAddress,
      items: items ?? this.items,
      subtotal: subtotal ?? this.subtotal,
      taxTotal: taxTotal ?? this.taxTotal,
      discountTotal: discountTotal ?? this.discountTotal,
      deliveryCharge: deliveryCharge ?? this.deliveryCharge,
      totalAmount: totalAmount ?? this.totalAmount,
      paymentType: paymentType ?? this.paymentType,
      codAmount: codAmount ?? this.codAmount,
      orderNote: orderNote ?? this.orderNote,
      restaurantName: restaurantName ?? this.restaurantName,
      restaurantAddress: restaurantAddress ?? this.restaurantAddress,
      restaurantPhone: restaurantPhone ?? this.restaurantPhone,
      pickupDistanceKm: pickupDistanceKm ?? this.pickupDistanceKm,
      pickupEtaMin: pickupEtaMin ?? this.pickupEtaMin,
      dropDistanceKm: dropDistanceKm ?? this.dropDistanceKm,
      dropEtaMin: dropEtaMin ?? this.dropEtaMin,
      earnings: earnings ?? this.earnings,
      createdAt: createdAt,
      assignedAt: assignedAt ?? this.assignedAt,
      acceptedAt: acceptedAt ?? this.acceptedAt,
      reachedRestaurantAt: reachedRestaurantAt ?? this.reachedRestaurantAt,
      pickedUpAt: pickedUpAt ?? this.pickedUpAt,
      outForDeliveryAt: outForDeliveryAt ?? this.outForDeliveryAt,
      reachedCustomerAt: reachedCustomerAt ?? this.reachedCustomerAt,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      failedAt: failedAt ?? this.failedAt,
      riderSlot: riderSlot ?? this.riderSlot,
      deliverySeq: clearDeliverySeq ? null : (deliverySeq ?? this.deliverySeq),
      cashCollected: cashCollected ?? this.cashCollected,
      otpFailedAttempts: otpFailedAttempts ?? this.otpFailedAttempts,
      otpResendCount: otpResendCount ?? this.otpResendCount,
      otpLocked: otpLocked ?? this.otpLocked,
      requiresOtp: requiresOtp ?? this.requiresOtp,
      pendingSync: pendingSync ?? this.pendingSync,
      cancelRequest:
          clearCancelRequest ? null : (cancelRequest ?? this.cancelRequest),
      cancelOrFailReason: cancelOrFailReason ?? this.cancelOrFailReason,
    );
  }
}

class _ParsedOrderMeta {
  const _ParsedOrderMeta({
    required this.displayNumber,
    required this.customerName,
    required this.customerPhone,
    required this.locality,
    required this.deliveryAddress,
    required this.items,
    required this.subtotal,
    required this.taxTotal,
    required this.discountTotal,
    required this.deliveryCharge,
    required this.totalAmount,
    required this.paymentType,
    required this.codAmount,
    required this.orderNote,
    required this.restaurantName,
    required this.restaurantAddress,
    required this.restaurantPhone,
    required this.distanceKm,
    required this.etaMin,
    required this.earnings,
  });

  final String displayNumber;
  final String customerName;
  final String? customerPhone;
  final String locality;
  final String deliveryAddress;
  final List<OrderItem> items;
  final double subtotal;
  final double taxTotal;
  final double discountTotal;
  final double deliveryCharge;
  final double totalAmount;
  final PaymentType paymentType;
  final double codAmount;
  final String? orderNote;
  final String? restaurantName;
  final String? restaurantAddress;
  final String? restaurantPhone;
  final double distanceKm;
  final int etaMin;
  final EarningsBreakdown earnings;
}

double? _asDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}

int? _asInt(dynamic value) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

String? _nonEmptyStr(dynamic value) {
  if (value == null) return null;
  final s = value.toString().trim();
  return s.isEmpty ? null : s;
}

_ParsedOrderMeta _extractOrderMetadata(
  Map<String, dynamic>? raw, {
  required String fallbackOrderId,
  required double? fallbackDistanceKm,
  required int? fallbackEtaMin,
  required AppConfig config,
  Order? existing,
}) {
  final orderNumber = _nonEmptyStr(
    raw?['orderNumber'] ?? raw?['invoiceNumber'] ?? raw?['orderCode'],
  );
  final displayNumber = orderNumber != null
      ? (orderNumber.startsWith('#') ? orderNumber : '#$orderNumber')
      : (existing?.displayNumber ??
          '#${fallbackOrderId.length > 6 ? fallbackOrderId.substring(fallbackOrderId.length - 6) : fallbackOrderId}');

  final customerMap = raw?['customer'] is Map<String, dynamic>
      ? raw!['customer'] as Map<String, dynamic>
      : null;
  final addressMap = raw?['address'] is Map<String, dynamic>
      ? raw!['address'] as Map<String, dynamic>
      : null;
  final restaurantMap = raw?['restaurant'] is Map<String, dynamic>
      ? raw!['restaurant'] as Map<String, dynamic>
      : null;

  final customerName = _nonEmptyStr(raw?['customerName']) ??
      _nonEmptyStr(customerMap?['name']) ??
      _nonEmptyStr(addressMap?['recipientName']) ??
      _nonEmptyStr(raw?['recipientName']) ??
      existing?.customerName ??
      'Customer';

  final customerPhone = _nonEmptyStr(raw?['customerPhone']) ??
      _nonEmptyStr(customerMap?['phone']) ??
      _nonEmptyStr(addressMap?['recipientPhone']) ??
      _nonEmptyStr(raw?['recipientPhone']) ??
      existing?.customerPhone;

  final addressParts = <String>[
    if (_nonEmptyStr(addressMap?['addressLine1']) != null)
      _nonEmptyStr(addressMap?['addressLine1'])!,
    if (_nonEmptyStr(addressMap?['addressLine2']) != null)
      _nonEmptyStr(addressMap?['addressLine2'])!,
    if (_nonEmptyStr(addressMap?['landmark']) != null)
      'Near ${_nonEmptyStr(addressMap?['landmark'])!}',
    if (_nonEmptyStr(addressMap?['city']) != null)
      _nonEmptyStr(addressMap?['city'])!,
    if (_nonEmptyStr(addressMap?['state']) != null)
      _nonEmptyStr(addressMap?['state'])!,
    if (_nonEmptyStr(addressMap?['postalCode']) != null)
      _nonEmptyStr(addressMap?['postalCode'])!,
  ];

  final deliveryAddress = _nonEmptyStr(raw?['deliveryAddress']) ??
      _nonEmptyStr(raw?['customerAddress']) ??
      (addressParts.isNotEmpty ? addressParts.join(', ') : null) ??
      existing?.deliveryAddress ??
      'Delivery address';

  final locality = _nonEmptyStr(raw?['locality']) ??
      _nonEmptyStr(addressMap?['landmark']) ??
      _nonEmptyStr(addressMap?['addressLine2']) ??
      _nonEmptyStr(addressMap?['city']) ??
      (existing?.locality != null && existing!.locality != 'Delivery address'
          ? existing.locality
          : null) ??
      deliveryAddress;

  final rawItems = raw?['items'] ?? raw?['orderItems'] ?? raw?['lines'];
  final items = <OrderItem>[];
  if (rawItems is List) {
    for (var i = 0; i < rawItems.length; i++) {
      final entry = rawItems[i];
      if (entry is Map<String, dynamic>) {
        final qty = (_asInt(entry['quantity']) ?? 1).clamp(1, 999);
        final rawModifiers = entry['modifiers'];
        final modNames = <String>[];
        var modsDelta = 0.0;
        if (rawModifiers is List) {
          for (final m in rawModifiers) {
            if (m is Map<String, dynamic>) {
              final mName = _nonEmptyStr(m['name']);
              final delta = _asDouble(m['priceDelta']) ?? 0.0;
              modsDelta += delta;
              if (mName != null) {
                modNames.add(mName);
              }
            } else if (m is String && m.trim().isNotEmpty) {
              modNames.add(m.trim());
            }
          }
        }
        final basePrice = _asDouble(entry['unitPrice']) ??
            _asDouble(entry['price']) ??
            ((_asDouble(entry['lineTotal']) ?? 0.0) / qty);
        items.add(
          OrderItem(
            id: entry['id']?.toString() ?? 'item-$i',
            name: _nonEmptyStr(entry['name']) ??
                _nonEmptyStr(entry['itemName']) ??
                'Item',
            quantity: qty,
            unitPrice: basePrice + modsDelta,
            variantName: _nonEmptyStr(entry['variantName']),
            modifiers: modNames,
            lineNote: _nonEmptyStr(entry['lineNote']),
          ),
        );
      }
    }
  }
  final resolvedItems =
      items.isNotEmpty ? items : (existing?.items ?? const <OrderItem>[]);

  final itemsSum =
      resolvedItems.fold<double>(0.0, (s, e) => s + e.lineTotal);
  final subtotal = _asDouble(raw?['subtotal']) ??
      (existing != null && existing.subtotal > 0 ? existing.subtotal : null) ??
      itemsSum;
  final taxTotal = _asDouble(raw?['taxTotal']) ??
      (existing != null && existing.taxTotal > 0 ? existing.taxTotal : 0.0);
  final discountTotal = _asDouble(raw?['discountTotal']) ??
      (existing != null && existing.discountTotal > 0
          ? existing.discountTotal
          : 0.0);
  final deliveryCharge = _asDouble(raw?['deliveryCharge']) ??
      _asDouble(raw?['deliveryFee']) ??
      (existing != null && existing.deliveryCharge > 0
          ? existing.deliveryCharge
          : 0.0);
  final totalAmount = _asDouble(raw?['totalAmount']) ??
      _asDouble(raw?['grandTotal']) ??
      (existing != null && existing.totalAmount > 0
          ? existing.totalAmount
          : null) ??
      (subtotal + taxTotal + deliveryCharge - discountTotal);

  String? paymentRaw = _nonEmptyStr(
    raw?['paymentMethod'] ?? raw?['paymentType'] ?? raw?['paymentMode'],
  )?.toUpperCase();
  if (paymentRaw == null && raw?['payments'] is List) {
    final payments = raw!['payments'] as List;
    for (final p in payments) {
      if (p is Map<String, dynamic>) {
        final mode = _nonEmptyStr(p['mode'])?.toUpperCase();
        if (mode != null) {
          paymentRaw = mode;
          break;
        }
      }
    }
  }
  final paymentType = (paymentRaw == 'COD' || paymentRaw == 'CASH')
      ? PaymentType.cod
      : (paymentRaw != null
          ? PaymentType.online
          : (existing?.paymentType ?? PaymentType.online));
  final codAmount = _asDouble(raw?['codAmount']) ??
      (existing != null && existing.codAmount > 0 ? existing.codAmount : null) ??
      (paymentType == PaymentType.cod ? totalAmount : 0.0);

  final distanceKm = fallbackDistanceKm ??
      _asDouble(raw?['distanceKm']) ??
      existing?.dropDistanceKm ??
      0.0;
  final etaMin = fallbackEtaMin ??
      _asInt(raw?['estimatedMinutes']) ??
      existing?.dropEtaMin ??
      0;

  final distancePay =
      ((distanceKm * config.perKmRate) * 100).round() / 100.0;
  final earnings = existing?.earnings ??
      EarningsBreakdown(
        baseFare: config.baseFare,
        distancePay: distancePay,
      );

  final restAddressParts = <String>[
    if (_nonEmptyStr(restaurantMap?['addressLine1']) != null)
      _nonEmptyStr(restaurantMap?['addressLine1'])!,
    if (_nonEmptyStr(restaurantMap?['addressLine2']) != null)
      _nonEmptyStr(restaurantMap?['addressLine2'])!,
    if (_nonEmptyStr(restaurantMap?['city']) != null)
      _nonEmptyStr(restaurantMap?['city'])!,
  ];

  return _ParsedOrderMeta(
    displayNumber: displayNumber,
    customerName: customerName,
    customerPhone: customerPhone,
    locality: locality,
    deliveryAddress: deliveryAddress,
    items: resolvedItems,
    subtotal: subtotal,
    taxTotal: taxTotal,
    discountTotal: discountTotal,
    deliveryCharge: deliveryCharge,
    totalAmount: totalAmount,
    paymentType: paymentType,
    codAmount: codAmount,
    orderNote: _nonEmptyStr(raw?['note']) ?? existing?.orderNote,
    restaurantName:
        _nonEmptyStr(restaurantMap?['name']) ?? existing?.restaurantName,
    restaurantAddress: (restAddressParts.isNotEmpty
            ? restAddressParts.join(', ')
            : _nonEmptyStr(restaurantMap?['address'])) ??
        existing?.restaurantAddress,
    restaurantPhone:
        _nonEmptyStr(restaurantMap?['phone']) ?? existing?.restaurantPhone,
    distanceKm: distanceKm,
    etaMin: etaMin,
    earnings: earnings,
  );
}
