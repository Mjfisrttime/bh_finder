/// Application-wide configuration constants and environment overrides.
class AppConfig {
  const AppConfig._();

  /// REST API base URL injected via `--dart-define=API_BASE_URL=...`
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000/api',
  );

  /// Default map focus (Tandag City, Surigao del Sur, Philippines).
  static const double defaultLat = 9.0658;
  static const double defaultLng = 126.1979;
  static const double defaultZoom = 12.0;

  /// Supported default cities shown across filters and forms.
  static const List<String> knownCities = <String>[
    'Tandag City',
    'San Miguel',
    'Other',
  ];

  /// Philippines approximate geographic bounding box for coordinate validation.
  static const double phMinLat = 4.5;
  static const double phMaxLat = 21.5;
  static const double phMinLng = 116.0;
  static const double phMaxLng = 127.5;

  /// Network timeouts.
  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration sendTimeout = Duration(seconds: 30);

  /// SharedPreferences storage keys.
  static const String authTokenKey = 'auth_token';
  static const String authUserKey = 'auth_user';

  /// Returns true when the coordinate lies within the Philippines bounding box.
  static bool isWithinPhilippines(double lat, double lng) {
    return lat >= phMinLat &&
        lat <= phMaxLat &&
        lng >= phMinLng &&
        lng <= phMaxLng;
  }

  /// Derives origin URL (scheme + host + port) from [apiBaseUrl] for resolving
  /// relative media paths if the API ever returns one.
  static String get apiOrigin {
    final uri = Uri.tryParse(apiBaseUrl);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return 'http://127.0.0.1:8000';
    }
    return uri.hasPort
        ? '${uri.scheme}://${uri.host}:${uri.port}'
        : '${uri.scheme}://${uri.host}';
  }

  /// Resolves a room photo URL cleanly whether absolute or relative.
  static String? resolvePhotoUrl(String? url) {
    if (url == null) return null;
    final trimmed = url.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final normalized = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return '$apiOrigin$normalized';
  }
}
