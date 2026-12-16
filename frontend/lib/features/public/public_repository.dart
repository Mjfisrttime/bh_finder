import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/map_models.dart';
import '../../core/models/search_models.dart';
import '../../core/network/api_client.dart';
import '../../core/utils/json_parsers.dart';

/// Builds a normalized GoRouter `/search` URI string matching BH FINDER's public
/// route contract.
///
/// When [onlyActiveAmenities] is `true` (e.g. navigating from Map Explorer),
/// only enabled amenity flags (`=1`) are included in the query string.
String buildSearchRoute(
  SearchFilters filters, {
  bool fromMap = false,
  bool onlyActiveAmenities = false,
}) {
  final params = <String, String>{
    'city': filters.city,
    'max_budget': filters.maxBudget.toString(),
  };

  if (onlyActiveAmenities) {
    if (filters.wifi) params['wifi'] = '1';
    if (filters.ac) params['ac'] = '1';
    if (filters.bathroom) params['bathroom'] = '1';
    if (filters.kitchen) params['kitchen'] = '1';
    if (filters.parking) params['parking'] = '1';
  } else {
    params['wifi'] = filters.wifi ? '1' : '0';
    params['ac'] = filters.ac ? '1' : '0';
    params['bathroom'] = filters.bathroom ? '1' : '0';
    params['kitchen'] = filters.kitchen ? '1' : '0';
    params['parking'] = filters.parking ? '1' : '0';
  }

  params['page'] = filters.page.toString();

  if (filters.perPage != 10) {
    params['per_page'] = filters.perPage.toString();
  }
  if (filters.cityOnly) {
    params['city_only'] = '1';
  }
  if (fromMap) {
    params['from_map'] = '1';
  }

  return Uri(path: '/search', queryParameters: params).toString();
}

/// Public discovery, AI room search, click telemetry, and map repository.
class PublicRepository {
  const PublicRepository(this._apiClient);

  final ApiClient _apiClient;

  /// `GET /api/cities` — Available cities and boarding house/room counts.
  Future<CitiesResponse> getCities() async {
    final data = await _apiClient.get('/cities');
    return CitiesResponse.fromJson(parseJsonMap(data));
  }

  /// `GET /api/rooms/search` — AI-ranked boarding house room search.
  Future<SearchResponse> searchRooms(SearchFilters filters) async {
    final data = await _apiClient.get(
      '/rooms/search',
      queryParameters: filters.toQueryParameters(),
    );
    return SearchResponse.fromJson(parseJsonMap(data));
  }

  /// `POST /api/rooms/{roomId}/click` — Logs seeker interest for AI training.
  Future<RoomClickResponse> logRoomClick(
    int roomId,
    SearchFilters activeFilters,
  ) async {
    final data = await _apiClient.post(
      '/rooms/$roomId/click',
      data: <String, dynamic>{
        'budget': activeFilters.maxBudget,
        'wifi': activeFilters.wifi,
        'ac': activeFilters.ac,
        'bathroom': activeFilters.bathroom,
        'kitchen': activeFilters.kitchen,
        'parking': activeFilters.parking,
      },
    );
    return RoomClickResponse.fromJson(parseJsonMap(data));
  }

  /// `GET /api/map/boarding-houses` — Boarding houses with coordinates and filters.
  Future<MapResponse> getMapBoardingHouses({
    String? city,
    int? maxPrice,
    String? status,
    bool wifi = false,
    bool ac = false,
    bool bathroom = false,
    bool kitchen = false,
    bool parking = false,
  }) async {
    final queryParameters = <String, dynamic>{};

    final trimmedCity = city?.trim();
    if (trimmedCity != null &&
        trimmedCity.isNotEmpty &&
        trimmedCity.toLowerCase() != 'all' &&
        trimmedCity.toLowerCase() != 'all cities') {
      queryParameters['city'] = trimmedCity;
    }

    if (maxPrice != null && maxPrice >= 0) {
      queryParameters['max_price'] = maxPrice;
    }

    final trimmedStatus = status?.trim().toLowerCase();
    if (trimmedStatus != null && trimmedStatus.isNotEmpty) {
      queryParameters['status'] = trimmedStatus;
    }

    if (wifi) queryParameters['wifi'] = 1;
    if (ac) queryParameters['ac'] = 1;
    if (bathroom) queryParameters['bathroom'] = 1;
    if (kitchen) queryParameters['kitchen'] = 1;
    if (parking) queryParameters['parking'] = 1;

    final data = await _apiClient.get(
      '/map/boarding-houses',
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    );
    return MapResponse.fromJson(parseJsonMap(data));
  }
}

final publicRepositoryProvider = Provider<PublicRepository>((ref) {
  return PublicRepository(ref.watch(apiClientProvider));
});

/// Cached cities & city stats provider for public search selectors.
final publicCitiesProvider = FutureProvider<CitiesResponse>((ref) {
  return ref.watch(publicRepositoryProvider).getCities();
});
