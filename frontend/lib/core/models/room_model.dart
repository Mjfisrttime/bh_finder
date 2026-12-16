import '../config/app_config.dart';
import '../utils/json_parsers.dart';

/// Immutable room model used across Owner and Admin portals.
class RoomModel {
  const RoomModel({
    required this.id,
    required this.bhId,
    required this.roomNumber,
    required this.price,
    required this.capacity,
    required this.status,
    required this.hasWifi,
    required this.hasAc,
    required this.hasBathroom,
    required this.hasKitchen,
    required this.hasParking,
    this.bhName,
    this.bhCity,
    this.description,
    this.photoFilename,
    this.photoUrl,
    this.tier,
    this.tierLabel,
    this.qualityScore,
    this.amenityCount = 0,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final int bhId;
  final String? bhName;
  final String? bhCity;
  final String roomNumber;
  final double price;
  final int capacity;
  final String status;
  final bool hasWifi;
  final bool hasAc;
  final bool hasBathroom;
  final bool hasKitchen;
  final bool hasParking;
  final String? description;
  final String? photoFilename;
  final String? photoUrl;
  final String? tier;
  final String? tierLabel;
  final double? qualityScore;
  final int amenityCount;
  final String? createdAt;
  final String? updatedAt;

  bool get isAvailable => status.trim().toLowerCase() == 'available';
  String get displayTierLabel =>
      (tierLabel != null && tierLabel!.trim().isNotEmpty)
          ? tierLabel!.trim().toUpperCase()
          : tierCodeToLabel(tier);

  String? get resolvedPhotoUrl => AppConfig.resolvePhotoUrl(photoUrl);

  factory RoomModel.fromJson(Map<String, dynamic> json) {
    final nestedBh = parseJsonMap(json['boarding_house']);
    final nestedTier = parseJsonMap(json['tier_classification']);

    final hasWifi = parseBool(json['has_wifi'] ?? json['wifi']);
    final hasAc = parseBool(json['has_ac'] ?? json['ac']);
    final hasBathroom = parseBool(json['has_bathroom'] ?? json['bathroom']);
    final hasKitchen = parseBool(json['has_kitchen'] ?? json['kitchen']);
    final hasParking = parseBool(json['has_parking'] ?? json['parking']);

    final computedAmenityCount = (hasWifi ? 1 : 0) +
        (hasAc ? 1 : 0) +
        (hasBathroom ? 1 : 0) +
        (hasKitchen ? 1 : 0) +
        (hasParking ? 1 : 0);

    final rawTier = parseNullableString(
      json['tier'] ?? nestedTier['assigned_tier'] ?? nestedTier['tier'],
    );
    final rawTierLabel = parseNullableString(
      json['tier_label'] ?? nestedTier['tier_label'],
    );

    return RoomModel(
      id: parseInt(json['id']),
      bhId: parseInt(json['bh_id'] ?? nestedBh['id']),
      bhName: parseNullableString(json['bh_name'] ?? nestedBh['name']),
      bhCity: parseNullableString(
        json['bh_city'] ?? json['city'] ?? nestedBh['city'],
      ),
      roomNumber: parseString(json['room_number'] ?? json['roomNumber']),
      price: parseDouble(json['price']),
      capacity: parseInt(json['capacity'], fallback: 1),
      status: parseString(json['status'], fallback: 'available'),
      hasWifi: hasWifi,
      hasAc: hasAc,
      hasBathroom: hasBathroom,
      hasKitchen: hasKitchen,
      hasParking: hasParking,
      description: parseNullableString(json['description']),
      photoFilename: parseNullableString(
        json['photo_filename'] ?? json['photoFilename'],
      ),
      photoUrl: parseNullableString(json['photo_url'] ?? json['photoUrl']),
      tier: rawTier,
      tierLabel: rawTierLabel ?? (rawTier != null ? tierCodeToLabel(rawTier) : null),
      qualityScore: parseNullableDouble(
        json['quality_score'] ?? nestedTier['quality_score'],
      ),
      amenityCount: parseInt(
        json['amenity_count'] ?? nestedTier['amenity_count'],
        fallback: computedAmenityCount,
      ),
      createdAt: parseNullableString(json['created_at']),
      updatedAt: parseNullableString(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'bh_id': bhId,
      'bh_name': bhName,
      'bh_city': bhCity,
      'room_number': roomNumber,
      'price': price,
      'capacity': capacity,
      'status': status,
      'has_wifi': hasWifi,
      'has_ac': hasAc,
      'has_bathroom': hasBathroom,
      'has_kitchen': hasKitchen,
      'has_parking': hasParking,
      'description': description,
      'photo_filename': photoFilename,
      'photo_url': photoUrl,
      'tier': tier,
      'tier_label': tierLabel,
      'quality_score': qualityScore,
      'amenity_count': amenityCount,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  RoomModel copyWith({
    int? id,
    int? bhId,
    String? bhName,
    String? bhCity,
    String? roomNumber,
    double? price,
    int? capacity,
    String? status,
    bool? hasWifi,
    bool? hasAc,
    bool? hasBathroom,
    bool? hasKitchen,
    bool? hasParking,
    String? description,
    String? photoFilename,
    String? photoUrl,
    String? tier,
    String? tierLabel,
    double? qualityScore,
    int? amenityCount,
    String? createdAt,
    String? updatedAt,
  }) {
    return RoomModel(
      id: id ?? this.id,
      bhId: bhId ?? this.bhId,
      bhName: bhName ?? this.bhName,
      bhCity: bhCity ?? this.bhCity,
      roomNumber: roomNumber ?? this.roomNumber,
      price: price ?? this.price,
      capacity: capacity ?? this.capacity,
      status: status ?? this.status,
      hasWifi: hasWifi ?? this.hasWifi,
      hasAc: hasAc ?? this.hasAc,
      hasBathroom: hasBathroom ?? this.hasBathroom,
      hasKitchen: hasKitchen ?? this.hasKitchen,
      hasParking: hasParking ?? this.hasParking,
      description: description ?? this.description,
      photoFilename: photoFilename ?? this.photoFilename,
      photoUrl: photoUrl ?? this.photoUrl,
      tier: tier ?? this.tier,
      tierLabel: tierLabel ?? this.tierLabel,
      qualityScore: qualityScore ?? this.qualityScore,
      amenityCount: amenityCount ?? this.amenityCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
