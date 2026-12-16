import 'package:dio/dio.dart';

import '../utils/json_parsers.dart';

/// Structured API exception mapped from Laravel JSON responses or Dio errors.
class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.fieldErrors = const <String, List<String>>{},
    this.rawData,
  });

  final int? statusCode;
  final String message;
  final Map<String, List<String>> fieldErrors;
  final dynamic rawData;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isValidationError => statusCode == 422;
  bool get isRateLimited => statusCode == 429;
  bool get isServerError => statusCode != null && statusCode! >= 500;

  /// Returns the first validation error message for [field], if present.
  String? firstErrorFor(String field) {
    final errors = fieldErrors[field];
    if (errors == null || errors.isEmpty) return null;
    return errors.first;
  }

  /// Returns a user-friendly summary combining [message] and the first field error.
  String get detailedMessage {
    if (fieldErrors.isEmpty) return message;
    final firstList = fieldErrors.values.firstWhere(
      (list) => list.isNotEmpty,
      orElse: () => const <String>[],
    );
    if (firstList.isEmpty) return message;
    final detail = firstList.first;
    if (message.toLowerCase().contains(detail.toLowerCase())) {
      return message;
    }
    return '$message: $detail';
  }

  static Map<String, List<String>> parseFieldErrors(dynamic rawErrors) {
    final result = <String, List<String>>{};
    if (rawErrors is Map) {
      rawErrors.forEach((key, value) {
        final field = key.toString();
        if (value is List) {
          final messages = value
              .map((e) => parseString(e).trim())
              .where((e) => e.isNotEmpty)
              .toList();
          if (messages.isNotEmpty) {
            result[field] = messages;
          }
        } else if (value != null) {
          final text = parseString(value).trim();
          if (text.isNotEmpty) {
            result[field] = <String>[text];
          }
        }
      });
    }
    return result;
  }

  factory ApiException.fromResponseData(
    dynamic data, {
    int? statusCode,
    String fallbackMessage = 'Request failed. Please try again.',
  }) {
    final map = parseJsonMap(data);
    final errors = parseFieldErrors(map['errors']);
    final apiMessage = parseNullableString(map['message']);

    String message = apiMessage ?? fallbackMessage;
    if (apiMessage == null && errors.isNotEmpty) {
      message = errors.values.first.first;
    }

    return ApiException(
      statusCode: statusCode,
      message: message,
      fieldErrors: errors,
      rawData: data,
    );
  }

  factory ApiException.fromDioException(DioException error) {
    final statusCode = error.response?.statusCode;
    final responseData = error.response?.data;

    if (responseData is Map) {
      return ApiException.fromResponseData(
        responseData,
        statusCode: statusCode,
        fallbackMessage: _defaultMessageForStatus(statusCode),
      );
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return ApiException(
          statusCode: statusCode,
          message: 'Connection timed out. Please check your internet and try again.',
        );
      case DioExceptionType.connectionError:
        return ApiException(
          statusCode: statusCode,
          message:
              'Unable to reach the BH Finder server. Please verify the API is running.',
        );
      case DioExceptionType.cancel:
        return ApiException(
          statusCode: statusCode,
          message: 'Request was cancelled.',
        );
      case DioExceptionType.badResponse:
        return ApiException(
          statusCode: statusCode,
          message: _defaultMessageForStatus(statusCode),
          rawData: responseData,
        );
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return ApiException(
          statusCode: statusCode,
          message: error.message?.trim().isNotEmpty == true
              ? error.message!.trim()
              : 'An unexpected network error occurred.',
        );
    }
  }

  static String _defaultMessageForStatus(int? statusCode) {
    switch (statusCode) {
      case 400:
        return 'Invalid request. Please check your input.';
      case 401:
        return 'Your session has expired. Please sign in again.';
      case 403:
        return 'You do not have permission to perform this action.';
      case 404:
        return 'The requested resource was not found.';
      case 422:
        return 'Validation failed. Please review the highlighted fields.';
      case 429:
        return 'Too many requests. Please wait a moment and try again.';
      default:
        if (statusCode != null && statusCode >= 500) {
          return 'A server error occurred. Please try again shortly.';
        }
        return 'Request failed. Please try again.';
    }
  }

  @override
  String toString() =>
      'ApiException(statusCode: $statusCode, message: $message, fieldErrors: $fieldErrors)';
}
