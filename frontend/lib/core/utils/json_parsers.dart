/// Defensive JSON parsing helpers that safely handle numeric strings,
/// MySQL boolean integers (`0`/`1`), and unexpected null values.
int parseInt(dynamic value, {int fallback = 0}) {
  if (value == null) return fallback;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is bool) return value ? 1 : 0;
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return fallback;
    final direct = int.tryParse(trimmed);
    if (direct != null) return direct;
    final asDouble = double.tryParse(trimmed);
    if (asDouble != null) return asDouble.toInt();
  }
  return fallback;
}

int? parseNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    final direct = int.tryParse(trimmed);
    if (direct != null) return direct;
    final asDouble = double.tryParse(trimmed);
    if (asDouble != null) return asDouble.toInt();
  }
  return null;
}

double parseDouble(dynamic value, {double fallback = 0.0}) {
  if (value == null) return fallback;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return fallback;
    return double.tryParse(trimmed) ?? fallback;
  }
  return fallback;
}

double? parseNullableDouble(dynamic value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    return double.tryParse(trimmed);
  }
  return null;
}

bool parseBool(dynamic value, {bool fallback = false}) {
  if (value == null) return fallback;
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final normalized = value.trim().toLowerCase();
    if (normalized == 'true' ||
        normalized == '1' ||
        normalized == 'yes' ||
        normalized == 'on') {
      return true;
    }
    if (normalized == 'false' ||
        normalized == '0' ||
        normalized == 'no' ||
        normalized == 'off' ||
        normalized.isEmpty) {
      return false;
    }
  }
  return fallback;
}

String parseString(dynamic value, {String fallback = ''}) {
  if (value == null) return fallback;
  if (value is String) return value;
  return value.toString();
}

String? parseNullableString(dynamic value) {
  if (value == null) return null;
  final str = value is String ? value : value.toString();
  final trimmed = str.trim();
  return trimmed.isEmpty ? null : trimmed;
}

Map<String, dynamic> parseJsonMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, val) => MapEntry(key.toString(), val));
  }
  return const <String, dynamic>{};
}

List<dynamic> parseJsonList(dynamic value) {
  if (value is List) return value;
  return const <dynamic>[];
}

/// Converts internal AI tier code (`LOW`, `MID`, `HIGH`) into UI label.
String tierCodeToLabel(String? tier) {
  switch ((tier ?? '').trim().toUpperCase()) {
    case 'LOW':
    case 'BASIC':
      return 'BASIC';
    case 'HIGH':
    case 'PREMIUM':
      return 'PREMIUM';
    case 'MID':
    case 'STANDARD':
    default:
      return 'STANDARD';
  }
}
