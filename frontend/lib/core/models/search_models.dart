import '../config/app_config.dart';
import '../utils/json_parsers.dart';

/// City statistics item returned by `GET /api/cities`.
class CityStat {
  const CityStat({
    required this.city,
    required this.boardingHouseCount,
    required this.availableRoomCount,
  });

  final String city;
  final int boardingHouseCount;
  final int availableRoomCount;

  factory CityStat.fromJson(Map<String, dynamic> json) {
    return CityStat(
      city: parseString(json['city']),
      boardingHouseCount: parseInt(
        json['boarding_house_count'] ?? json['bh_count'],
      ),
      availableRoomCount: parseInt(
        json['available_room_count'] ?? json['available_rooms'],
      ),
    );
  }
}

/// Response payload for `GET /api/cities`.
class CitiesResponse {
  const CitiesResponse({
    required this.cities,
    required this.cityStats,
  });

  final List<String> cities;
  final List<CityStat> cityStats;

  factory CitiesResponse.fromJson(Map<String, dynamic> json) {
    final cities = parseJsonList(json['cities'])
        .map((e) => parseString(e))
        .where((e) => e.isNotEmpty)
        .toList();
    final stats = parseJsonList(json['city_stats'])
        .map((e) => CityStat.fromJson(parseJsonMap(e)))
        .toList();
    return CitiesResponse(cities: cities, cityStats: stats);
  }
}

/// AI match score breakdown returned on each `RoomSearchResult`.
class ScoreBreakdown {
  const ScoreBreakdown({
    required this.priceScore,
    required this.locationScore,
    required this.amenityScore,
  });

  final double priceScore;
  final double locationScore;
  final double amenityScore;

  factory ScoreBreakdown.fromJson(Map<String, dynamic> json) {
    return ScoreBreakdown(
      priceScore: parseDouble(json['price_score']),
      locationScore: parseDouble(json['location_score']),
      amenityScore: parseDouble(json['amenity_score']),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'price_score': priceScore,
        'location_score': locationScore,
        'amenity_score': amenityScore,
      };
}

/// Single room search result matching `RoomSearchDTO`.
class RoomSearchResult {
  const RoomSearchResult({
    required this.id,
    required this.bhId,
    required this.bhName,
    required this.address,
    required this.city,
    required this.roomNumber,
    required this.price,
    required this.capacity,
    required this.status,
    required this.hasWifi,
    required this.hasAc,
    required this.hasBathroom,
    required this.hasKitchen,
    required this.hasParking,
    required this.matchScore,
    required this.badgeLevel,
    required this.scoreBreakdown,
    this.barangay,
    this.bhContact,
    this.latitude,
    this.longitude,
    this.description,
    this.photoFilename,
    this.photoUrl,
    this.tier,
    this.tierLabel,
    this.qualityScore,
    this.amenityCount = 0,
  });

  final int id;
  final int bhId;
  final String bhName;
  final String address;
  final String city;
  final String? barangay;
  final String? bhContact;
  final double? latitude;
  final double? longitude;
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
  final double matchScore;
  final String badgeLevel;
  final ScoreBreakdown scoreBreakdown;

  bool get hasCoordinates => latitude != null && longitude != null;
  bool get isAvailable => status.trim().toLowerCase() == 'available';
  String? get resolvedPhotoUrl => AppConfig.resolvePhotoUrl(photoUrl);
  String get displayTierLabel =>
      (tierLabel != null && tierLabel!.trim().isNotEmpty)
          ? tierLabel!.trim().toUpperCase()
          : tierCodeToLabel(tier);

  factory RoomSearchResult.fromJson(Map<String, dynamic> json) {
    final hasWifi = parseBool(json['has_wifi']);
    final hasAc = parseBool(json['has_ac']);
    final hasBathroom = parseBool(json['has_bathroom']);
    final hasKitchen = parseBool(json['has_kitchen']);
    final hasParking = parseBool(json['has_parking']);

    final computedAmenityCount = (hasWifi ? 1 : 0) +
        (hasAc ? 1 : 0) +
        (hasBathroom ? 1 : 0) +
        (hasKitchen ? 1 : 0) +
        (hasParking ? 1 : 0);

    final rawTier = parseNullableString(json['tier']);
    final rawTierLabel = parseNullableString(json['tier_label']);
    final matchScore = parseDouble(json['match_score']);

    String fallbackBadgeLevel() {
      if (matchScore >= 95) return 'perfect';
      if (matchScore >= 75) return 'high';
      if (matchScore >= 50) return 'medium';
      return 'low';
    }

    return RoomSearchResult(
      id: parseInt(json['id']),
      bhId: parseInt(json['bh_id']),
      bhName: parseString(json['bh_name']),
      address: parseString(json['address']),
      city: parseString(json['city']),
      barangay: parseNullableString(json['barangay']),
      bhContact: parseNullableString(
        json['bh_contact'] ?? json['contact_number'],
      ),
      latitude: parseNullableDouble(json['latitude']),
      longitude: parseNullableDouble(json['longitude']),
      roomNumber: parseString(json['room_number']),
      price: parseDouble(json['price']),
      capacity: parseInt(json['capacity'], fallback: 1),
      status: parseString(json['status'], fallback: 'available'),
      hasWifi: hasWifi,
      hasAc: hasAc,
      hasBathroom: hasBathroom,
      hasKitchen: hasKitchen,
      hasParking: hasParking,
      description: parseNullableString(json['description']),
      photoFilename: parseNullableString(json['photo_filename']),
      photoUrl: parseNullableString(json['photo_url']),
      tier: rawTier,
      tierLabel: rawTierLabel ?? (rawTier != null ? tierCodeToLabel(rawTier) : null),
      qualityScore: parseNullableDouble(json['quality_score']),
      amenityCount: parseInt(
        json['amenity_count'],
        fallback: computedAmenityCount,
      ),
      matchScore: matchScore,
      badgeLevel: parseString(
        json['badge_level'],
        fallback: fallbackBadgeLevel(),
      ),
      scoreBreakdown: ScoreBreakdown.fromJson(
        parseJsonMap(json['score_breakdown']),
      ),
    );
  }
}

/// Active search criteria sent to and returned by `/api/rooms/search`.
class SearchFilters {
  const SearchFilters({
    required this.city,
    this.maxBudget = 5000,
    this.wifi = false,
    this.ac = false,
    this.bathroom = false,
    this.kitchen = false,
    this.parking = false,
    this.page = 1,
    this.perPage = 10,
    this.cityOnly = false,
  });

  final String city;
  final int maxBudget;
  final bool wifi;
  final bool ac;
  final bool bathroom;
  final bool kitchen;
  final bool parking;
  final int page;
  final int perPage;
  final bool cityOnly;

  int get selectedAmenityCount =>
      (wifi ? 1 : 0) +
      (ac ? 1 : 0) +
      (bathroom ? 1 : 0) +
      (kitchen ? 1 : 0) +
      (parking ? 1 : 0);

  factory SearchFilters.fromJson(Map<String, dynamic> json) {
    return SearchFilters(
      city: parseString(json['city']),
      maxBudget: parseInt(
        json['max_budget'] ?? json['budget'],
        fallback: 5000,
      ),
      wifi: parseBool(json['wifi'] ?? json['wants_wifi']),
      ac: parseBool(json['ac'] ?? json['wants_ac']),
      bathroom: parseBool(json['bathroom'] ?? json['wants_bathroom']),
      kitchen: parseBool(json['kitchen'] ?? json['wants_kitchen']),
      parking: parseBool(json['parking'] ?? json['wants_parking']),
      page: parseInt(json['page'], fallback: 1),
      perPage: parseInt(json['per_page'], fallback: 10),
      cityOnly: parseBool(json['city_only']),
    );
  }

  Map<String, dynamic> toQueryParameters() {
    return <String, dynamic>{
      'city': city,
      'max_budget': maxBudget,
      'wifi': wifi ? 1 : 0,
      'ac': ac ? 1 : 0,
      'bathroom': bathroom ? 1 : 0,
      'kitchen': kitchen ? 1 : 0,
      'parking': parking ? 1 : 0,
      'page': page,
      'per_page': perPage,
      'city_only': cityOnly ? 1 : 0,
    };
  }

  SearchFilters copyWith({
    String? city,
    int? maxBudget,
    bool? wifi,
    bool? ac,
    bool? bathroom,
    bool? kitchen,
    bool? parking,
    int? page,
    int? perPage,
    bool? cityOnly,
  }) {
    return SearchFilters(
      city: city ?? this.city,
      maxBudget: maxBudget ?? this.maxBudget,
      wifi: wifi ?? this.wifi,
      ac: ac ?? this.ac,
      bathroom: bathroom ?? this.bathroom,
      kitchen: kitchen ?? this.kitchen,
      parking: parking ?? this.parking,
      page: page ?? this.page,
      perPage: perPage ?? this.perPage,
      cityOnly: cityOnly ?? this.cityOnly,
    );
  }
}

/// Pagination metadata returned by `/api/rooms/search`.
class SearchMeta {
  const SearchMeta({
    required this.currentPage,
    required this.perPage,
    required this.total,
    required this.lastPage,
  });

  final int currentPage;
  final int perPage;
  final int total;
  final int lastPage;

  bool get hasNextPage => currentPage < lastPage;
  bool get hasPrevPage => currentPage > 1;

  factory SearchMeta.fromJson(Map<String, dynamic> json) {
    return SearchMeta(
      currentPage: parseInt(json['current_page'], fallback: 1),
      perPage: parseInt(json['per_page'], fallback: 10),
      total: parseInt(json['total']),
      lastPage: parseInt(json['last_page'], fallback: 1),
    );
  }
}

/// Full response payload for `/api/rooms/search`.
class SearchResponse {
  const SearchResponse({
    required this.rooms,
    required this.mapMarkers,
    required this.appliedFilters,
    required this.meta,
  });

  final List<RoomSearchResult> rooms;
  final List<RoomSearchResult> mapMarkers;
  final SearchFilters appliedFilters;
  final SearchMeta meta;

  factory SearchResponse.fromJson(Map<String, dynamic> json) {
    final rooms = parseJsonList(json['rooms'])
        .map((item) => RoomSearchResult.fromJson(parseJsonMap(item)))
        .toList();
    final markersRaw = parseJsonList(json['map_markers']);
    final mapMarkers = markersRaw.isNotEmpty
        ? markersRaw
            .map((item) => RoomSearchResult.fromJson(parseJsonMap(item)))
            .toList()
        : rooms;

    return SearchResponse(
      rooms: rooms,
      mapMarkers: mapMarkers,
      appliedFilters: SearchFilters.fromJson(
        parseJsonMap(json['applied_filters']),
      ),
      meta: SearchMeta.fromJson(parseJsonMap(json['meta'])),
    );
  }
}

/// Response payload for `POST /api/rooms/{room}/click`.
class RoomClickResponse {
  const RoomClickResponse({
    required this.logged,
    required this.trainingTriggered,
    this.city,
    this.tier,
  });

  final bool logged;
  final bool trainingTriggered;
  final String? city;
  final String? tier;

  factory RoomClickResponse.fromJson(Map<String, dynamic> json) {
    return RoomClickResponse(
      logged: parseBool(json['logged']),
      trainingTriggered: parseBool(json['training_triggered']),
      city: parseNullableString(json['city']),
      tier: parseNullableString(json['tier']),
    );
  }
}
