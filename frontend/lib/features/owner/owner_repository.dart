import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/models.dart';
import '../../core/network/api_client.dart';
import '../../core/utils/json_parsers.dart';

/// Provides [OwnerRepository] backed by the shared [ApiClient].
final ownerRepositoryProvider = Provider<OwnerRepository>((ref) {
  return OwnerRepository(ref.watch(apiClientProvider));
});

/// Repository encapsulating all Owner Portal REST API endpoints (`/api/owner/*`).
class OwnerRepository {
  const OwnerRepository(this._client);

  final ApiClient _client;

  /// `GET /api/owner/dashboard`
  Future<OwnerDashboardData> getDashboard() async {
    final data = await _client.get('/owner/dashboard');
    return OwnerDashboardData.fromJson(parseJsonMap(data));
  }

  /// `GET /api/owner/boarding-houses`
  Future<List<BoardingHouseModel>> getBoardingHouses({
    String? search,
    String? city,
  }) async {
    final query = <String, dynamic>{};
    final trimmedSearch = search?.trim();
    if (trimmedSearch != null && trimmedSearch.isNotEmpty) {
      query['search'] = trimmedSearch;
    }
    final trimmedCity = city?.trim();
    if (trimmedCity != null &&
        trimmedCity.isNotEmpty &&
        trimmedCity.toLowerCase() != 'all') {
      query['city'] = trimmedCity;
    }

    final data = await _client.get(
      '/owner/boarding-houses',
      queryParameters: query.isEmpty ? null : query,
    );

    final List<dynamic> rawList;
    if (data is List) {
      rawList = data;
    } else {
      final map = parseJsonMap(data);
      rawList = parseJsonList(
        map['boarding_houses'] ?? map['items'] ?? map['data'],
      );
    }

    return rawList
        .map((item) => BoardingHouseModel.fromJson(parseJsonMap(item)))
        .toList();
  }

  /// `GET /api/owner/boarding-houses/{id}`
  Future<BoardingHouseModel> getBoardingHouse(int id) async {
    final data = await _client.get('/owner/boarding-houses/$id');
    return _extractBoardingHouse(data);
  }

  /// `POST /api/owner/boarding-houses`
  Future<BoardingHouseModel> createBoardingHouse(
    Map<String, dynamic> payload,
  ) async {
    final data = await _client.post('/owner/boarding-houses', data: payload);
    return _extractBoardingHouse(data);
  }

  /// `PUT /api/owner/boarding-houses/{id}`
  Future<BoardingHouseModel> updateBoardingHouse(
    int id,
    Map<String, dynamic> payload,
  ) async {
    final data = await _client.put(
      '/owner/boarding-houses/$id',
      data: payload,
    );
    return _extractBoardingHouse(data);
  }

  /// `DELETE /api/owner/boarding-houses/{id}`
  Future<void> deleteBoardingHouse(int id) async {
    await _client.delete('/owner/boarding-houses/$id');
  }

  /// `GET /api/owner/boarding-houses/{bhId}/rooms`
  ///
  /// Gracefully handles both `{ boarding_house, rooms }` envelopes and
  /// direct room arrays by fetching the boarding house details if omitted.
  Future<({BoardingHouseModel boardingHouse, List<RoomModel> rooms})> getRooms(
    int bhId,
  ) async {
    final data = await _client.get('/owner/boarding-houses/$bhId/rooms');

    if (data is List) {
      final rooms = data
          .map((item) => RoomModel.fromJson(parseJsonMap(item)))
          .toList();
      final boardingHouse = await getBoardingHouse(bhId);
      return (boardingHouse: boardingHouse, rooms: rooms);
    }

    final map = parseJsonMap(data);
    final rawBh = parseJsonMap(map['boarding_house']);
    final rawRoomsList = parseJsonList(
      map.containsKey('rooms') ? map['rooms'] : rawBh['rooms'],
    );
    final rooms = rawRoomsList
        .map((item) => RoomModel.fromJson(parseJsonMap(item)))
        .toList();

    final BoardingHouseModel boardingHouse;
    if (rawBh.isNotEmpty) {
      boardingHouse = BoardingHouseModel.fromJson(rawBh);
    } else if (map.containsKey('name') && map.containsKey('city')) {
      boardingHouse = BoardingHouseModel.fromJson(map);
    } else {
      boardingHouse = await getBoardingHouse(bhId);
    }

    return (boardingHouse: boardingHouse, rooms: rooms);
  }

  /// `GET /api/owner/rooms/{roomId}`
  Future<RoomModel> getRoom(int roomId) async {
    final data = await _client.get('/owner/rooms/$roomId');
    return _extractRoom(data);
  }

  /// Multipart `POST /api/owner/boarding-houses/{bhId}/rooms`
  Future<RoomModel> createRoom(
    int bhId,
    Map<String, dynamic> fields, {
    Uint8List? photoBytes,
    String? photoName,
  }) async {
    final data = await _client.postMultipart(
      '/owner/boarding-houses/$bhId/rooms',
      fields: fields,
      fileBytes: photoBytes,
      filename: photoName,
      fileField: 'photo',
    );
    return _extractRoom(data);
  }

  /// Multipart `POST /api/owner/rooms/{roomId}` with `_method: PUT`
  Future<RoomModel> updateRoom(
    int roomId,
    Map<String, dynamic> fields, {
    Uint8List? photoBytes,
    String? photoName,
    bool removePhoto = false,
  }) async {
    final mergedFields = <String, dynamic>{
      ...fields,
      if (removePhoto) 'remove_photo': true,
    };

    final data = await _client.postMultipart(
      '/owner/rooms/$roomId',
      fields: mergedFields,
      fileBytes: photoBytes,
      filename: photoName,
      fileField: 'photo',
      methodOverride: 'PUT',
    );
    return _extractRoom(data);
  }

  /// `DELETE /api/owner/rooms/{roomId}`
  Future<void> deleteRoom(int roomId) async {
    await _client.delete('/owner/rooms/$roomId');
  }

  /// `POST /api/owner/price-preview`
  Future<PricePreviewResult> getPricePreview({
    required int bhId,
    required int capacity,
    required bool hasWifi,
    required bool hasAc,
    required bool hasBathroom,
    required bool hasKitchen,
    required bool hasParking,
  }) async {
    final data = await _client.post(
      '/owner/price-preview',
      data: <String, dynamic>{
        'bh_id': bhId,
        'capacity': capacity,
        'has_wifi': hasWifi,
        'has_ac': hasAc,
        'has_bathroom': hasBathroom,
        'has_kitchen': hasKitchen,
        'has_parking': hasParking,
      },
    );

    final map = parseJsonMap(data);
    final nested = parseJsonMap(
      map['preview'] ?? map['recommendation'] ?? map['prediction'],
    );
    return PricePreviewResult.fromJson(nested.isNotEmpty ? nested : map);
  }

  /// `GET /api/owner/pricing-insights`
  Future<PricingInsightsResponse> getPricingInsights() async {
    final data = await _client.get('/owner/pricing-insights');
    return PricingInsightsResponse.fromJson(parseJsonMap(data));
  }

  BoardingHouseModel _extractBoardingHouse(dynamic data) {
    final map = parseJsonMap(data);
    final nested = parseJsonMap(map['boarding_house']);
    return BoardingHouseModel.fromJson(nested.isNotEmpty ? nested : map);
  }

  RoomModel _extractRoom(dynamic data) {
    final map = parseJsonMap(data);
    final nested = parseJsonMap(map['room']);
    return RoomModel.fromJson(nested.isNotEmpty ? nested : map);
  }
}
