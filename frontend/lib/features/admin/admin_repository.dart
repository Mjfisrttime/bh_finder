import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/models.dart';
import '../../core/network/api_client.dart';
import '../../core/utils/json_parsers.dart';

/// Riverpod provider exposing [AdminRepository].
final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository(ref.watch(apiClientProvider));
});

/// Repository encapsulating all `/api/admin/*` REST API calls.
class AdminRepository {
  const AdminRepository(this._client);

  final ApiClient _client;

  /// Fetches platform-wide admin KPIs via `GET /admin/dashboard`.
  Future<AdminDashboardData> getDashboard() async {
    final data = await _client.get('/admin/dashboard');
    return AdminDashboardData.fromJson(parseJsonMap(data));
  }

  /// Fetches all registered owners via `GET /admin/owners`.
  Future<List<AdminOwnerSummary>> getOwners() async {
    final data = await _client.get('/admin/owners');
    final rawList = _extractList(data, const <String>['owners', 'users', 'items']);
    return rawList
        .map((item) => AdminOwnerSummary.fromJson(parseJsonMap(item)))
        .toList();
  }

  /// Fetches boarding houses across the platform via `GET /admin/boarding-houses`.
  Future<List<BoardingHouseModel>> getBoardingHouses({
    String? search,
    String? city,
    int? ownerId,
  }) async {
    final params = <String, dynamic>{};
    if (search != null && search.trim().isNotEmpty) {
      params['search'] = search.trim();
    }
    if (city != null && city.trim().isNotEmpty && city.toLowerCase() != 'all') {
      params['city'] = city.trim();
    }
    if (ownerId != null && ownerId > 0) {
      params['owner_id'] = ownerId;
    }

    final data = await _client.get(
      '/admin/boarding-houses',
      queryParameters: params.isEmpty ? null : params,
    );
    final rawList = _extractList(
      data,
      const <String>['boarding_houses', 'boardingHouses', 'items'],
    );
    return rawList
        .map((item) => BoardingHouseModel.fromJson(parseJsonMap(item)))
        .toList();
  }

  /// Fetches a single boarding house via `GET /admin/boarding-houses/{id}`.
  Future<BoardingHouseModel> getBoardingHouse(int id) async {
    final data = await _client.get('/admin/boarding-houses/$id');
    return BoardingHouseModel.fromJson(
      _extractObject(data, const <String>['boarding_house', 'boardingHouse']),
    );
  }

  /// Creates a boarding house assigned to an owner via `POST /admin/boarding-houses`.
  Future<BoardingHouseModel> createBoardingHouse(
    Map<String, dynamic> payload,
  ) async {
    final data = await _client.post('/admin/boarding-houses', data: payload);
    return BoardingHouseModel.fromJson(
      _extractObject(data, const <String>['boarding_house', 'boardingHouse']),
    );
  }

  /// Updates an existing boarding house via `PUT /admin/boarding-houses/{id}`.
  Future<BoardingHouseModel> updateBoardingHouse(
    int id,
    Map<String, dynamic> payload,
  ) async {
    final data = await _client.put('/admin/boarding-houses/$id', data: payload);
    return BoardingHouseModel.fromJson(
      _extractObject(data, const <String>['boarding_house', 'boardingHouse']),
    );
  }

  /// Deletes a boarding house via `DELETE /admin/boarding-houses/{id}`.
  Future<void> deleteBoardingHouse(int id) async {
    await _client.delete('/admin/boarding-houses/$id');
  }

  /// Fetches all rooms across the platform via `GET /admin/rooms`.
  Future<List<RoomModel>> getAllRooms({
    int? bhId,
    String? city,
    String? status,
    String? search,
  }) async {
    final params = <String, dynamic>{};
    if (bhId != null && bhId > 0) {
      params['bh_id'] = bhId;
    }
    if (city != null && city.trim().isNotEmpty && city.toLowerCase() != 'all') {
      params['city'] = city.trim();
    }
    if (status != null &&
        status.trim().isNotEmpty &&
        status.toLowerCase() != 'all') {
      params['status'] = status.trim().toLowerCase();
    }
    if (search != null && search.trim().isNotEmpty) {
      params['search'] = search.trim();
    }

    final data = await _client.get(
      '/admin/rooms',
      queryParameters: params.isEmpty ? null : params,
    );
    final rawList = _extractList(data, const <String>['rooms', 'items']);
    return rawList
        .map((item) => RoomModel.fromJson(parseJsonMap(item)))
        .toList();
  }

  /// Fetches a specific boarding house and its rooms via
  /// `GET /admin/boarding-houses/{bhId}/rooms`.
  Future<({BoardingHouseModel boardingHouse, List<RoomModel> rooms})>
      getBoardingHouseRooms(int bhId) async {
    final data = await _client.get('/admin/boarding-houses/$bhId/rooms');
    final map = parseJsonMap(data);

    BoardingHouseModel boardingHouse;
    final rawBh = parseJsonMap(map['boarding_house'] ?? map['boardingHouse']);
    if (rawBh.isNotEmpty) {
      boardingHouse = BoardingHouseModel.fromJson(rawBh);
    } else if (map.containsKey('id') && map.containsKey('name')) {
      boardingHouse = BoardingHouseModel.fromJson(map);
    } else {
      boardingHouse = await getBoardingHouse(bhId);
    }

    final rawRooms = _extractList(
      map.containsKey('rooms') ? map['rooms'] : data,
      const <String>['rooms', 'items'],
    );
    final rooms = rawRooms.map((item) {
      final room = RoomModel.fromJson(parseJsonMap(item));
      if ((room.bhName == null || room.bhName!.isEmpty) ||
          (room.bhCity == null || room.bhCity!.isEmpty)) {
        return room.copyWith(
          bhName: room.bhName ?? boardingHouse.name,
          bhCity: room.bhCity ?? boardingHouse.city,
        );
      }
      return room;
    }).toList();

    return (boardingHouse: boardingHouse, rooms: rooms);
  }

  /// Fetches a single room via `GET /admin/rooms/{roomId}`.
  Future<RoomModel> getRoom(int roomId) async {
    final data = await _client.get('/admin/rooms/$roomId');
    return RoomModel.fromJson(_extractObject(data, const <String>['room']));
  }

  /// Creates a room under [bhId] via multipart `POST /admin/boarding-houses/{bhId}/rooms`.
  Future<RoomModel> createRoom(
    int bhId,
    Map<String, dynamic> fields, {
    Uint8List? photoBytes,
    String? photoName,
  }) async {
    final data = await _client.postMultipart(
      '/admin/boarding-houses/$bhId/rooms',
      fields: fields,
      fileBytes: photoBytes,
      filename: photoName,
      fileField: 'photo',
    );
    return RoomModel.fromJson(_extractObject(data, const <String>['room']));
  }

  /// Updates an existing room via multipart `POST /admin/rooms/{roomId}` with `_method: PUT`.
  Future<RoomModel> updateRoom(
    int roomId,
    Map<String, dynamic> fields, {
    Uint8List? photoBytes,
    String? photoName,
    bool removePhoto = false,
  }) async {
    final payload = Map<String, dynamic>.from(fields);
    if (removePhoto) {
      payload['remove_photo'] = true;
    }

    final data = await _client.postMultipart(
      '/admin/rooms/$roomId',
      fields: payload,
      fileBytes: photoBytes,
      filename: photoName,
      fileField: 'photo',
      methodOverride: 'PUT',
    );
    return RoomModel.fromJson(_extractObject(data, const <String>['room']));
  }

  /// Deletes a room via `DELETE /admin/rooms/{roomId}`.
  Future<void> deleteRoom(int roomId) async {
    await _client.delete('/admin/rooms/$roomId');
  }

  /// Fetches AI model training status, learned weights, tier stats, and logs
  /// via `GET /admin/ai/status`.
  Future<AiAdminStatusResponse> getAiStatus() async {
    final data = await _client.get('/admin/ai/status');
    return AiAdminStatusResponse.fromJson(parseJsonMap(data));
  }

  /// Triggers city-level or platform-wide AI model training via `POST /admin/ai/train`.
  Future<TrainRunResult> trainModels({
    String? city,
    bool reclassifyRooms = true,
  }) async {
    final payload = <String, dynamic>{
      if (city != null && city.trim().isNotEmpty) 'city': city.trim(),
      'reclassify_rooms': reclassifyRooms,
    };

    final envelope = await _client.postEnvelope(
      '/admin/ai/train',
      data: payload,
      options: Options(receiveTimeout: const Duration(seconds: 90)),
    );
    return TrainRunResult.fromJson(
      envelope.dataMap,
      fallbackMessage:
          envelope.message.isNotEmpty ? envelope.message : null,
    );
  }

  List<dynamic> _extractList(dynamic raw, List<String> candidateKeys) {
    if (raw is List) return raw;
    final map = parseJsonMap(raw);
    for (final key in candidateKeys) {
      if (map[key] is List) {
        return map[key] as List<dynamic>;
      }
    }
    if (map['data'] is List) {
      return map['data'] as List<dynamic>;
    }
    return const <dynamic>[];
  }

  Map<String, dynamic> _extractObject(dynamic raw, List<String> candidateKeys) {
    final map = parseJsonMap(raw);
    for (final key in candidateKeys) {
      final candidate = parseJsonMap(map[key]);
      if (candidate.isNotEmpty) return candidate;
    }
    return map;
  }
}
