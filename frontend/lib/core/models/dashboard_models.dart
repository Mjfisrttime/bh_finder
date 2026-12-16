import '../utils/json_parsers.dart';
import 'boarding_house_model.dart';
import 'user_model.dart';

/// Owner portal KPI & summary payload returned by `GET /api/owner/dashboard`.
class OwnerDashboardData {
  const OwnerDashboardData({
    required this.totalBh,
    required this.totalRooms,
    required this.availableRooms,
    required this.occupiedRooms,
    required this.avgPrice,
    required this.occupancyRate,
    this.user,
    this.recentBoardingHouses = const <BoardingHouseModel>[],
  });

  final int totalBh;
  final int totalRooms;
  final int availableRooms;
  final int occupiedRooms;
  final double avgPrice;
  final double occupancyRate;
  final UserModel? user;
  final List<BoardingHouseModel> recentBoardingHouses;

  factory OwnerDashboardData.fromJson(Map<String, dynamic> json) {
    final stats = parseJsonMap(json['stats']).isNotEmpty
        ? parseJsonMap(json['stats'])
        : json;

    final rawUser = parseJsonMap(json['user']);
    final houses = parseJsonList(
      json['recent_boarding_houses'] ?? json['boarding_houses'],
    ).map((e) => BoardingHouseModel.fromJson(parseJsonMap(e))).toList();

    return OwnerDashboardData(
      totalBh: parseInt(stats['total_bh']),
      totalRooms: parseInt(stats['total_rooms']),
      availableRooms: parseInt(stats['available_rooms']),
      occupiedRooms: parseInt(stats['occupied_rooms']),
      avgPrice: parseDouble(stats['avg_price']),
      occupancyRate: parseDouble(stats['occupancy_rate']),
      user: rawUser.isNotEmpty ? UserModel.fromJson(rawUser) : null,
      recentBoardingHouses: houses,
    );
  }
}

/// Admin platform-wide KPI summary returned by `GET /api/admin/dashboard`.
class AdminDashboardData {
  const AdminDashboardData({
    required this.totalBh,
    required this.totalRooms,
    required this.availableRooms,
    required this.occupiedRooms,
    required this.totalOwners,
    required this.occupancyRate,
    required this.totalSearches,
    required this.totalTrainingSamples,
    required this.trainedCities,
  });

  final int totalBh;
  final int totalRooms;
  final int availableRooms;
  final int occupiedRooms;
  final int totalOwners;
  final double occupancyRate;
  final int totalSearches;
  final int totalTrainingSamples;
  final int trainedCities;

  factory AdminDashboardData.fromJson(Map<String, dynamic> json) {
    final stats = parseJsonMap(json['stats']).isNotEmpty
        ? parseJsonMap(json['stats'])
        : json;

    return AdminDashboardData(
      totalBh: parseInt(stats['total_bh']),
      totalRooms: parseInt(stats['total_rooms']),
      availableRooms: parseInt(stats['available_rooms']),
      occupiedRooms: parseInt(stats['occupied_rooms']),
      totalOwners: parseInt(stats['total_owners']),
      occupancyRate: parseDouble(stats['occupancy_rate']),
      totalSearches: parseInt(stats['total_searches']),
      totalTrainingSamples: parseInt(stats['total_training_samples']),
      trainedCities: parseInt(stats['trained_cities']),
    );
  }
}

/// Owner account summary item returned by `GET /api/admin/owners`.
class AdminOwnerSummary {
  const AdminOwnerSummary({
    required this.id,
    required this.email,
    required this.fullName,
    required this.boardingHousesCount,
    required this.roomsCount,
    this.phone,
    this.role = 'owner',
    this.createdAt,
    this.availableRoomsCount = 0,
  });

  final int id;
  final String email;
  final String fullName;
  final String? phone;
  final String role;
  final String? createdAt;
  final int boardingHousesCount;
  final int roomsCount;
  final int availableRoomsCount;

  factory AdminOwnerSummary.fromJson(Map<String, dynamic> json) {
    return AdminOwnerSummary(
      id: parseInt(json['id']),
      email: parseString(json['email']),
      fullName: parseString(json['full_name'] ?? json['name']),
      phone: parseNullableString(json['phone']),
      role: parseString(json['role'], fallback: 'owner'),
      createdAt: parseNullableString(json['created_at']),
      boardingHousesCount: parseInt(
        json['boarding_houses_count'] ?? json['bh_count'],
      ),
      roomsCount: parseInt(json['rooms_count'] ?? json['total_rooms']),
      availableRoomsCount: parseInt(json['available_rooms_count']),
    );
  }
}
