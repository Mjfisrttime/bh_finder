import '../config/app_config.dart';
import '../utils/json_parsers.dart';

/// Boarding house marker payload returned by `GET /api/map/boarding-houses`.
class MapBoardingHouse {
  const MapBoardingHouse({
    required this.id,
    required this.name,
    required this.address,
    required this.city,
    required this.totalRooms,
    required this.availableRooms,
    required this.minPrice,
    required this.maxPrice,
    required this.hasWifi,
    required this.hasAc,
    required this.hasBathroom,
    required this.hasKitchen,
    required this.hasParking,
    this.barangay,
    this.contactNumber,
    this.latitude,
    this.longitude,
  });

  final int id;
  final String name;
  final String address;
  final String city;
  final String? barangay;
  final String? contactNumber;
  final double? latitude;
  final double? longitude;
  final int totalRooms;
  final int availableRooms;
  final double minPrice;
  final double maxPrice;
  final bool hasWifi;
  final bool hasAc;
  final bool hasBathroom;
  final bool hasKitchen;
  final bool hasParking;

  bool get hasCoordinates => latitude != null && longitude != null;
  bool get hasAvailableRooms => availableRooms > 0;

  factory MapBoardingHouse.fromJson(Map<String, dynamic> json) {
    return MapBoardingHouse(
      id: parseInt(json['id']),
      name: parseString(json['name']),
      address: parseString(json['address']),
      city: parseString(json['city']),
      barangay: parseNullableString(json['barangay']),
      contactNumber: parseNullableString(
        json['contact_number'] ?? json['contactNumber'],
      ),
      latitude: parseNullableDouble(json['latitude']),
      longitude: parseNullableDouble(json['longitude']),
      totalRooms: parseInt(json['total_rooms'] ?? json['rooms_count']),
      availableRooms: parseInt(
        json['available_rooms'] ?? json['available_rooms_count'],
      ),
      minPrice: parseDouble(json['min_price']),
      maxPrice: parseDouble(json['max_price']),
      hasWifi: parseBool(json['has_wifi']),
      hasAc: parseBool(json['has_ac']),
      hasBathroom: parseBool(json['has_bathroom']),
      hasKitchen: parseBool(json['has_kitchen']),
      hasParking: parseBool(json['has_parking']),
    );
  }
}

/// Min/max room price range across map markers.
class PriceBounds {
  const PriceBounds({
    required this.min,
    required this.max,
  });

  final double min;
  final double max;

  factory PriceBounds.fromJson(Map<String, dynamic> json) {
    return PriceBounds(
      min: parseDouble(json['min'], fallback: 0),
      max: parseDouble(json['max'], fallback: 10000),
    );
  }
}

/// Default map center coordinate pair.
class MapCenter {
  const MapCenter({
    required this.lat,
    required this.lng,
  });

  final double lat;
  final double lng;

  factory MapCenter.fromJson(Map<String, dynamic> json) {
    return MapCenter(
      lat: parseDouble(json['lat'], fallback: AppConfig.defaultLat),
      lng: parseDouble(
        json['lng'] ?? json['lon'],
        fallback: AppConfig.defaultLng,
      ),
    );
  }
}

/// Full response payload for `GET /api/map/boarding-houses`.
class MapResponse {
  const MapResponse({
    required this.boardingHouses,
    required this.cities,
    required this.priceBounds,
    required this.defaultCenter,
  });

  final List<MapBoardingHouse> boardingHouses;
  final List<String> cities;
  final PriceBounds priceBounds;
  final MapCenter defaultCenter;

  factory MapResponse.fromJson(Map<String, dynamic> json) {
    final houses = parseJsonList(json['boarding_houses'])
        .map((e) => MapBoardingHouse.fromJson(parseJsonMap(e)))
        .toList();
    final cities = parseJsonList(json['cities'])
        .map((e) => parseString(e))
        .where((e) => e.isNotEmpty)
        .toList();

    return MapResponse(
      boardingHouses: houses,
      cities: cities,
      priceBounds: PriceBounds.fromJson(parseJsonMap(json['price_bounds'])),
      defaultCenter: MapCenter.fromJson(parseJsonMap(json['default_center'])),
    );
  }
}

/// Single geocoding candidate returned by `GET /api/geocode/search`.
class GeocodeResult {
  const GeocodeResult({
    required this.displayName,
    required this.lat,
    required this.lon,
    this.type,
  });

  final String displayName;
  final double lat;
  final double lon;
  final String? type;

  double get lng => lon;

  factory GeocodeResult.fromJson(Map<String, dynamic> json) {
    return GeocodeResult(
      displayName: parseString(json['display_name'] ?? json['name']),
      lat: parseDouble(json['lat']),
      lon: parseDouble(json['lon'] ?? json['lng']),
      type: parseNullableString(json['type']),
    );
  }
}
