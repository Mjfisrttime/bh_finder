import '../utils/json_parsers.dart';
import 'room_model.dart';

/// Immutable boarding house model used across Owner and Admin portals.
class BoardingHouseModel {
  const BoardingHouseModel({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.address,
    required this.city,
    this.ownerName,
    this.ownerEmail,
    this.barangay,
    this.description,
    this.contactNumber,
    this.latitude,
    this.longitude,
    this.roomsCount = 0,
    this.availableRoomsCount = 0,
    this.rooms = const <RoomModel>[],
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final int ownerId;
  final String? ownerName;
  final String? ownerEmail;
  final String name;
  final String address;
  final String city;
  final String? barangay;
  final String? description;
  final String? contactNumber;
  final double? latitude;
  final double? longitude;
  final int roomsCount;
  final int availableRoomsCount;
  final List<RoomModel> rooms;
  final String? createdAt;
  final String? updatedAt;

  bool get hasCoordinates => latitude != null && longitude != null;
  int get occupiedRoomsCount =>
      (roomsCount - availableRoomsCount).clamp(0, roomsCount);

  factory BoardingHouseModel.fromJson(Map<String, dynamic> json) {
    final nestedOwner = parseJsonMap(json['owner']);
    final parsedRooms = parseJsonList(json['rooms'])
        .map((item) => RoomModel.fromJson(parseJsonMap(item)))
        .toList();

    final roomsCount = parseNullableInt(
          json['rooms_count'] ?? json['total_rooms'],
        ) ??
        parsedRooms.length;

    final availableCount = parseNullableInt(
          json['available_rooms_count'] ?? json['available_rooms'],
        ) ??
        parsedRooms.where((r) => r.isAvailable).length;

    return BoardingHouseModel(
      id: parseInt(json['id']),
      ownerId: parseInt(json['owner_id'] ?? nestedOwner['id']),
      ownerName: parseNullableString(
        json['owner_name'] ??
            nestedOwner['full_name'] ??
            nestedOwner['name'],
      ),
      ownerEmail: parseNullableString(
        json['owner_email'] ?? nestedOwner['email'],
      ),
      name: parseString(json['name']),
      address: parseString(json['address']),
      city: parseString(json['city']),
      barangay: parseNullableString(json['barangay']),
      description: parseNullableString(json['description']),
      contactNumber: parseNullableString(
        json['contact_number'] ?? json['contactNumber'],
      ),
      latitude: parseNullableDouble(json['latitude']),
      longitude: parseNullableDouble(json['longitude']),
      roomsCount: roomsCount,
      availableRoomsCount: availableCount,
      rooms: parsedRooms,
      createdAt: parseNullableString(json['created_at']),
      updatedAt: parseNullableString(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'owner_id': ownerId,
      'owner_name': ownerName,
      'owner_email': ownerEmail,
      'name': name,
      'address': address,
      'city': city,
      'barangay': barangay,
      'description': description,
      'contact_number': contactNumber,
      'latitude': latitude,
      'longitude': longitude,
      'rooms_count': roomsCount,
      'available_rooms_count': availableRoomsCount,
      'rooms': rooms.map((r) => r.toJson()).toList(),
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  BoardingHouseModel copyWith({
    int? id,
    int? ownerId,
    String? ownerName,
    String? ownerEmail,
    String? name,
    String? address,
    String? city,
    String? barangay,
    String? description,
    String? contactNumber,
    double? latitude,
    double? longitude,
    int? roomsCount,
    int? availableRoomsCount,
    List<RoomModel>? rooms,
    String? createdAt,
    String? updatedAt,
  }) {
    return BoardingHouseModel(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      ownerName: ownerName ?? this.ownerName,
      ownerEmail: ownerEmail ?? this.ownerEmail,
      name: name ?? this.name,
      address: address ?? this.address,
      city: city ?? this.city,
      barangay: barangay ?? this.barangay,
      description: description ?? this.description,
      contactNumber: contactNumber ?? this.contactNumber,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      roomsCount: roomsCount ?? this.roomsCount,
      availableRoomsCount: availableRoomsCount ?? this.availableRoomsCount,
      rooms: rooms ?? this.rooms,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
