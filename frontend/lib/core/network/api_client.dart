import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../utils/json_parsers.dart';
import 'api_exception.dart';

/// Holds the active Sanctum bearer token in memory for Dio request headers.
class AuthTokenNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setToken(String? token) {
    final cleaned = token?.trim();
    state = (cleaned == null || cleaned.isEmpty) ? null : cleaned;
  }

  void clear() {
    state = null;
  }
}

final authTokenProvider = NotifierProvider<AuthTokenNotifier, String?>(
  AuthTokenNotifier.new,
);

/// Broadcasts 401 Unauthorized API events so `AuthNotifier` can auto-logout
/// stale or revoked Sanctum tokens without creating circular provider imports.
final unauthorizedEventsProvider = Provider<StreamController<void>>((ref) {
  final controller = StreamController<void>.broadcast();
  ref.onDispose(controller.close);
  return controller;
});

/// Standard Laravel API response envelope `{ success, message, data, meta, errors }`.
class ApiEnvelope {
  const ApiEnvelope({
    required this.success,
    required this.message,
    this.data,
    this.meta,
    this.errors = const <String, List<String>>{},
    this.statusCode,
  });

  final bool success;
  final String message;
  final dynamic data;
  final Map<String, dynamic>? meta;
  final Map<String, List<String>> errors;
  final int? statusCode;

  Map<String, dynamic> get dataMap => parseJsonMap(data);
  List<dynamic> get dataList => parseJsonList(data);

  factory ApiEnvelope.fromResponse(Response<dynamic> response) {
    final raw = response.data;
    if (raw is Map) {
      final map = parseJsonMap(raw);
      final hasEnvelopeShape = map.containsKey('success') ||
          map.containsKey('data') ||
          map.containsKey('errors') ||
          map.containsKey('meta');
      if (hasEnvelopeShape) {
        final rawMeta = map['meta'];
        return ApiEnvelope(
          success: parseBool(map['success'], fallback: true),
          message: parseString(map['message']),
          data: map.containsKey('data') ? map['data'] : map,
          meta: rawMeta is Map ? parseJsonMap(rawMeta) : null,
          errors: ApiException.parseFieldErrors(map['errors']),
          statusCode: response.statusCode,
        );
      }
      return ApiEnvelope(
        success: true,
        message: '',
        data: map,
        statusCode: response.statusCode,
      );
    }

    return ApiEnvelope(
      success: true,
      message: '',
      data: raw,
      statusCode: response.statusCode,
    );
  }
}

/// Configured `Dio` singleton provider with Bearer token injection and 401 listener.
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: AppConfig.connectTimeout,
      receiveTimeout: AppConfig.receiveTimeout,
      sendTimeout: AppConfig.sendTimeout,
      headers: const <String, dynamic>{
        'Accept': 'application/json',
        'X-Requested-With': 'XMLHttpRequest',
      },
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        final token = ref.read(authTokenProvider);
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        } else {
          options.headers.remove('Authorization');
        }
        handler.next(options);
      },
      onError: (error, handler) {
        final statusCode = error.response?.statusCode;
        final rawPath = error.requestOptions.path;
        final normalizedPath =
            (Uri.tryParse(rawPath)?.path ?? rawPath).replaceAll(
          RegExp(r'/+$'),
          '',
        );
        final hadAuthHeader =
            error.requestOptions.headers['Authorization'] != null;
        final isAuthLifecycleEndpoint =
            normalizedPath.endsWith('/auth/login') ||
                normalizedPath.endsWith('/auth/register') ||
                normalizedPath.endsWith('/auth/me') ||
                normalizedPath.endsWith('/auth/logout');

        if (statusCode == 401 && hadAuthHeader && !isAuthLifecycleEndpoint) {
          final bus = ref.read(unauthorizedEventsProvider);
          if (!bus.isClosed) {
            bus.add(null);
          }
        }
        handler.next(error);
      },
    ),
  );

  return dio;
});

/// High-level web-safe HTTP client wrapping `Dio` and standard Laravel envelopes.
final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(ref.watch(dioProvider));
});

class ApiClient {
  const ApiClient(this.dio);

  final Dio dio;

  Future<ApiEnvelope> getEnvelope(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    return _execute(
      () => dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      ),
    );
  }

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    final envelope = await getEnvelope(
      path,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    );
    return envelope.data;
  }

  Future<ApiEnvelope> postEnvelope(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    return _execute(
      () => dio.post<dynamic>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      ),
    );
  }

  Future<dynamic> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    final envelope = await postEnvelope(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    );
    return envelope.data;
  }

  Future<ApiEnvelope> putEnvelope(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    return _execute(
      () => dio.put<dynamic>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      ),
    );
  }

  Future<dynamic> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    final envelope = await putEnvelope(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    );
    return envelope.data;
  }

  Future<ApiEnvelope> deleteEnvelope(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    return _execute(
      () => dio.delete<dynamic>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      ),
    );
  }

  Future<dynamic> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    final envelope = await deleteEnvelope(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    );
    return envelope.data;
  }

  /// Creates a web-safe `MultipartFile` purely from in-memory [bytes] and [filename]
  /// (never relies on `dart:io` `File`).
  static MultipartFile multipartFileFromBytes({
    required Uint8List bytes,
    required String filename,
    String? mimeType,
  }) {
    final resolvedType = mimeType != null
        ? DioMediaType.parse(mimeType)
        : _inferImageMediaType(filename);

    return MultipartFile.fromBytes(
      bytes,
      filename: filename,
      contentType: resolvedType,
    );
  }

  /// Sends a web-safe `multipart/form-data` POST request (supporting Laravel
  /// `_method=PUT` overrides for room edits with photo uploads).
  Future<ApiEnvelope> postMultipartEnvelope(
    String path, {
    required Map<String, dynamic> fields,
    Uint8List? fileBytes,
    String? filename,
    String fileField = 'photo',
    String? mimeType,
    String? methodOverride,
    Map<String, dynamic>? queryParameters,
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    final formMap = <String, dynamic>{};

    fields.forEach((key, value) {
      if (value == null) return;
      if (value is bool) {
        // Laravel multipart validation expects '1' or '0' for boolean fields.
        formMap[key] = value ? '1' : '0';
      } else {
        formMap[key] = value.toString();
      }
    });

    if (methodOverride != null && methodOverride.trim().isNotEmpty) {
      formMap['_method'] = methodOverride.trim().toUpperCase();
    }

    if (fileBytes != null && fileBytes.isNotEmpty) {
      final safeName = (filename != null && filename.trim().isNotEmpty)
          ? filename.trim()
          : 'upload.jpg';
      formMap[fileField] = multipartFileFromBytes(
        bytes: fileBytes,
        filename: safeName,
        mimeType: mimeType,
      );
    }

    final formData = FormData.fromMap(formMap);

    return _execute(
      () => dio.post<dynamic>(
        path,
        data: formData,
        queryParameters: queryParameters,
        onSendProgress: onSendProgress,
        cancelToken: cancelToken,
        options: Options(contentType: 'multipart/form-data'),
      ),
    );
  }

  Future<dynamic> postMultipart(
    String path, {
    required Map<String, dynamic> fields,
    Uint8List? fileBytes,
    String? filename,
    String fileField = 'photo',
    String? mimeType,
    String? methodOverride,
    Map<String, dynamic>? queryParameters,
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    final envelope = await postMultipartEnvelope(
      path,
      fields: fields,
      fileBytes: fileBytes,
      filename: filename,
      fileField: fileField,
      mimeType: mimeType,
      methodOverride: methodOverride,
      queryParameters: queryParameters,
      onSendProgress: onSendProgress,
      cancelToken: cancelToken,
    );
    return envelope.data;
  }

  Future<ApiEnvelope> _execute(
    Future<Response<dynamic>> Function() request,
  ) async {
    try {
      final response = await request();
      final envelope = ApiEnvelope.fromResponse(response);
      if (!envelope.success) {
        throw ApiException(
          statusCode: response.statusCode,
          message: envelope.message.isNotEmpty
              ? envelope.message
              : 'Request failed. Please try again.',
          fieldErrors: envelope.errors,
          rawData: response.data,
        );
      }
      return envelope;
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    } on ApiException {
      rethrow;
    } catch (error) {
      throw ApiException(
        message: 'Unexpected client error: $error',
      );
    }
  }

  static DioMediaType _inferImageMediaType(String filename) {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.png')) return DioMediaType('image', 'png');
    if (lower.endsWith('.webp')) return DioMediaType('image', 'webp');
    if (lower.endsWith('.gif')) return DioMediaType('image', 'gif');
    if (lower.endsWith('.bmp')) return DioMediaType('image', 'bmp');
    return DioMediaType('image', 'jpeg');
  }
}
