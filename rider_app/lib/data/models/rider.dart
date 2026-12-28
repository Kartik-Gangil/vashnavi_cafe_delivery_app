import 'package:rider_app/data/models/delivery_api_models.dart';

// @req FR-PROF-01 @req FR-DASH-01 @req NFR-COMP-03
enum AccountStatus { active, suspended, deactivated }

enum WorkStatus { online, offline }

enum LocationPermissionLevel {
  notAsked,
  denied,
  permanentlyDenied,
  whileInUseOnly,
  alwaysGranted,
  servicesDisabled,
}

enum PreferredNavApp { googleMaps, systemChooser }

class RiderProfile {
  const RiderProfile({
    required this.id,
    required this.name,
    required this.mobileNumber,
    required this.vehicleType,
    required this.vehicleModel,
    required this.vehicleRegNumber,
    required this.isEv,
    required this.isVerified,
    required this.accountStatus,
    this.restaurantId,
    this.photoUrl,
    this.partnerStatus = DeliveryPartnerStatus.offline,
    this.isActive = true,
    this.lastLatitude,
    this.lastLongitude,
    this.lastLocationAt,
  });

  final String id;
  final String name;
  final String mobileNumber;
  final String vehicleType;
  final String vehicleModel;
  final String vehicleRegNumber;
  final bool isEv;
  final bool isVerified;
  final AccountStatus accountStatus;
  final String? restaurantId;
  final String? photoUrl;
  final DeliveryPartnerStatus partnerStatus;
  final bool isActive;
  final double? lastLatitude;
  final double? lastLongitude;
  final DateTime? lastLocationAt;

  String get firstName {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.isEmpty ? name : parts.first;
  }

  WorkStatus get derivedWorkStatus =>
      (partnerStatus == DeliveryPartnerStatus.available ||
              partnerStatus == DeliveryPartnerStatus.busy)
          ? WorkStatus.online
          : WorkStatus.offline;

  RiderProfile copyWith({
    String? id,
    String? name,
    String? mobileNumber,
    String? vehicleType,
    String? vehicleModel,
    String? vehicleRegNumber,
    bool? isEv,
    bool? isVerified,
    AccountStatus? accountStatus,
    String? restaurantId,
    String? photoUrl,
    DeliveryPartnerStatus? partnerStatus,
    bool? isActive,
    double? lastLatitude,
    double? lastLongitude,
    DateTime? lastLocationAt,
  }) {
    return RiderProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      vehicleType: vehicleType ?? this.vehicleType,
      vehicleModel: vehicleModel ?? this.vehicleModel,
      vehicleRegNumber: vehicleRegNumber ?? this.vehicleRegNumber,
      isEv: isEv ?? this.isEv,
      isVerified: isVerified ?? this.isVerified,
      accountStatus: accountStatus ?? this.accountStatus,
      restaurantId: restaurantId ?? this.restaurantId,
      photoUrl: photoUrl ?? this.photoUrl,
      partnerStatus: partnerStatus ?? this.partnerStatus,
      isActive: isActive ?? this.isActive,
      lastLatitude: lastLatitude ?? this.lastLatitude,
      lastLongitude: lastLongitude ?? this.lastLongitude,
      lastLocationAt: lastLocationAt ?? this.lastLocationAt,
    );
  }

  factory RiderProfile.fromAuthRider(DeliveryAuthRiderDto dto) {
    final accountStatus = dto.status == DeliveryPartnerStatus.suspended
        ? AccountStatus.suspended
        : AccountStatus.active;
    return RiderProfile(
      id: dto.id,
      restaurantId: dto.restaurantId,
      name: dto.name,
      mobileNumber: dto.phone,
      vehicleType: 'Bike',
      vehicleModel: 'Delivery Vehicle',
      vehicleRegNumber: '—',
      isEv: false,
      isVerified: dto.isVerified,
      accountStatus: accountStatus,
      partnerStatus: dto.status,
      isActive: dto.status != DeliveryPartnerStatus.suspended,
    );
  }

  factory RiderProfile.fromApiProfile(DeliveryPartnerProfileDto dto) {
    final accountStatus = dto.status == DeliveryPartnerStatus.suspended
        ? AccountStatus.suspended
        : (dto.isActive ? AccountStatus.active : AccountStatus.deactivated);
    final vehicleType = dto.vehicleType ?? 'Vehicle';
    return RiderProfile(
      id: dto.id,
      restaurantId: dto.restaurantId,
      name: dto.name,
      mobileNumber: dto.phone,
      photoUrl: dto.photoUrl,
      vehicleType: vehicleType,
      vehicleModel: vehicleType,
      vehicleRegNumber: dto.vehicleNumber ?? '—',
      isEv: vehicleType.toUpperCase().contains('EV'),
      isVerified: dto.isVerified,
      accountStatus: accountStatus,
      partnerStatus: dto.status,
      isActive: dto.isActive,
      lastLatitude: dto.lastLatitude,
      lastLongitude: dto.lastLongitude,
      lastLocationAt: dto.lastLocationAt,
    );
  }
}
