import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../models/user_model.dart';
import '../network/api_client.dart';
import '../network/api_exception.dart';
import '../utils/json_parsers.dart';

/// Lifecycle states of authentication session.
enum AuthStatus {
  initial,
  loading,
  authenticated,
  unauthenticated,
}

/// Immutable authentication state exposed by [authProvider].
class AuthState {
  const AuthState({
    required this.status,
    this.user,
    this.token,
    this.error,
    this.fieldErrors = const <String, List<String>>{},
  });

  const AuthState.initial() : this(status: AuthStatus.initial);

  const AuthState.loading({UserModel? user, String? token})
      : this(status: AuthStatus.loading, user: user, token: token);

  const AuthState.authenticated({
    required UserModel user,
    required String token,
  }) : this(
          status: AuthStatus.authenticated,
          user: user,
          token: token,
        );

  const AuthState.unauthenticated({
    String? error,
    Map<String, List<String>> fieldErrors = const <String, List<String>>{},
  }) : this(
          status: AuthStatus.unauthenticated,
          error: error,
          fieldErrors: fieldErrors,
        );

  final AuthStatus status;
  final UserModel? user;
  final String? token;
  final String? error;
  final Map<String, List<String>> fieldErrors;

  bool get isInitial => status == AuthStatus.initial;
  bool get isLoading => status == AuthStatus.loading;
  bool get isAuthenticated =>
      status == AuthStatus.authenticated && user != null && token != null;
  bool get isUnauthenticated => status == AuthStatus.unauthenticated;
  bool get isAdmin => isAuthenticated && (user?.isAdmin ?? false);
  bool get isOwner => isAuthenticated && (user?.isOwner ?? false);

  String get dashboardRoute {
    if (isAdmin) return '/admin/dashboard';
    if (isOwner) return '/owner/dashboard';
    return '/';
  }

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    String? token,
    String? error,
    Map<String, List<String>>? fieldErrors,
    bool clearError = false,
    bool clearUser = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      token: clearUser ? null : (token ?? this.token),
      error: clearError ? null : (error ?? this.error),
      fieldErrors: clearError
          ? const <String, List<String>>{}
          : (fieldErrors ?? this.fieldErrors),
    );
  }
}

/// Manages Sanctum authentication, `SharedPreferences` persistence,
/// `/auth/me` hydration, and automatic logout on HTTP 401 responses.
class AuthNotifier extends Notifier<AuthState> {
  StreamSubscription<void>? _unauthorizedSub;
  bool _handlingUnauthorized = false;

  @override
  AuthState build() {
    final unauthorizedController = ref.read(unauthorizedEventsProvider);
    _unauthorizedSub = unauthorizedController.stream.listen((_) {
      _handleUnauthorizedEvent();
    });
    ref.onDispose(() {
      _unauthorizedSub?.cancel();
      _unauthorizedSub = null;
    });

    return const AuthState.initial();
  }

  /// Restores persisted credentials from `SharedPreferences` and validates
  /// them against `GET /api/auth/me`.
  Future<void> hydrate() async {
    state = const AuthState.loading();
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedToken = prefs.getString(AppConfig.authTokenKey)?.trim();
      final savedUserJson = prefs.getString(AppConfig.authUserKey);

      if (savedToken == null || savedToken.isEmpty) {
        ref.read(authTokenProvider.notifier).clear();
        state = const AuthState.unauthenticated();
        return;
      }

      UserModel? cachedUser;
      if (savedUserJson != null && savedUserJson.isNotEmpty) {
        try {
          cachedUser = UserModel.fromJson(
            parseJsonMap(jsonDecode(savedUserJson)),
          );
        } catch (_) {
          cachedUser = null;
        }
      }

      ref.read(authTokenProvider.notifier).setToken(savedToken);

      try {
        final data = await ref.read(apiClientProvider).get('/auth/me');
        final dataMap = parseJsonMap(data);
        final userMap = dataMap.containsKey('user')
            ? parseJsonMap(dataMap['user'])
            : dataMap;
        final freshUser = UserModel.fromJson(userMap);

        await _persistSession(token: savedToken, user: freshUser);
        state = AuthState.authenticated(user: freshUser, token: savedToken);
      } on ApiException catch (error) {
        if (error.isUnauthorized || error.isForbidden) {
          await _clearPersistedSession();
          ref.read(authTokenProvider.notifier).clear();
          state = const AuthState.unauthenticated();
        } else if (cachedUser != null) {
          // Keep cached session on transient connectivity issues.
          state = AuthState.authenticated(user: cachedUser, token: savedToken);
        } else {
          ref.read(authTokenProvider.notifier).clear();
          state = AuthState.unauthenticated(error: error.message);
        }
      }
    } catch (_) {
      ref.read(authTokenProvider.notifier).clear();
      state = const AuthState.unauthenticated();
    }
  }

  /// Signs in an owner or admin via `POST /api/auth/login`.
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    state = const AuthState.loading();
    try {
      final data = await ref.read(apiClientProvider).post(
        '/auth/login',
        data: <String, dynamic>{
          'email': email.trim(),
          'password': password,
        },
      );
      final map = parseJsonMap(data);
      final token = parseString(map['token']).trim();
      final user = UserModel.fromJson(parseJsonMap(map['user']));

      if (token.isEmpty) {
        state = const AuthState.unauthenticated(
          error: 'Server did not return an authentication token.',
        );
        return false;
      }

      ref.read(authTokenProvider.notifier).setToken(token);
      await _persistSession(token: token, user: user);
      state = AuthState.authenticated(user: user, token: token);
      return true;
    } on ApiException catch (error) {
      ref.read(authTokenProvider.notifier).clear();
      state = AuthState.unauthenticated(
        error: error.message,
        fieldErrors: error.fieldErrors,
      );
      return false;
    } catch (error) {
      ref.read(authTokenProvider.notifier).clear();
      state = AuthState.unauthenticated(
        error: 'Sign in failed: $error',
      );
      return false;
    }
  }

  /// Registers a new boarding house owner via `POST /api/auth/register`.
  Future<bool> register({
    required String email,
    required String fullName,
    required String password,
    required String passwordConfirmation,
    String? phone,
  }) async {
    state = const AuthState.loading();
    try {
      final payload = <String, dynamic>{
        'email': email.trim(),
        'full_name': fullName.trim(),
        'password': password,
        'password_confirmation': passwordConfirmation,
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      };

      final data = await ref.read(apiClientProvider).post(
        '/auth/register',
        data: payload,
      );
      final map = parseJsonMap(data);
      final token = parseString(map['token']).trim();
      final user = UserModel.fromJson(parseJsonMap(map['user']));

      if (token.isEmpty) {
        state = const AuthState.unauthenticated(
          error: 'Registration succeeded, but no session token was returned.',
        );
        return false;
      }

      ref.read(authTokenProvider.notifier).setToken(token);
      await _persistSession(token: token, user: user);
      state = AuthState.authenticated(user: user, token: token);
      return true;
    } on ApiException catch (error) {
      ref.read(authTokenProvider.notifier).clear();
      state = AuthState.unauthenticated(
        error: error.message,
        fieldErrors: error.fieldErrors,
      );
      return false;
    } catch (error) {
      ref.read(authTokenProvider.notifier).clear();
      state = AuthState.unauthenticated(
        error: 'Registration failed: $error',
      );
      return false;
    }
  }

  /// Updates the authenticated user's profile via `PUT /api/auth/profile`.
  ///
  /// Persists the refreshed user and updates [AuthState] immediately so
  /// sidebar, navbar, and portal views reflect changes live without signing out.
  /// Rethrows [ApiException] cleanly without clearing authenticated state.
  Future<UserModel> updateProfile({
    required String fullName,
    required String email,
    String? phone,
  }) async {
    final requestToken = state.token ?? ref.read(authTokenProvider);
    final trimmedPhone = phone?.trim();
    final payload = <String, dynamic>{
      'full_name': fullName.trim(),
      'email': email.trim(),
      'phone': (trimmedPhone == null || trimmedPhone.isEmpty)
          ? null
          : trimmedPhone,
    };

    final data = await ref.read(apiClientProvider).put(
      '/auth/profile',
      data: payload,
    );
    final dataMap = parseJsonMap(data);
    final userMap = dataMap.containsKey('user')
        ? parseJsonMap(dataMap['user'])
        : dataMap;
    final updatedUser = UserModel.fromJson(userMap);

    if (updatedUser.id <= 0 || updatedUser.email.isEmpty) {
      throw const ApiException(
        message: 'Server returned an invalid profile response.',
      );
    }

    if (requestToken != null &&
        requestToken.isNotEmpty &&
        state.isAuthenticated &&
        state.token == requestToken) {
      await _persistSession(token: requestToken, user: updatedUser);
      if (state.isAuthenticated && state.token == requestToken) {
        state = AuthState.authenticated(user: updatedUser, token: requestToken);
      }
    }

    return updatedUser;
  }

  /// Updates the authenticated user's password via `PUT /api/auth/password`.
  ///
  /// Keeps the current session active and rethrows [ApiException] cleanly
  /// without mutating [AuthState].
  Future<void> updatePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) async {
    await ref.read(apiClientProvider).put(
      '/auth/password',
      data: <String, dynamic>{
        'current_password': currentPassword,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );
  }

  /// Revokes the active Sanctum token (best effort) and clears local session state.
  Future<void> logout({bool callApi = true}) async {
    final currentToken = state.token ?? ref.read(authTokenProvider);
    if (callApi && currentToken != null && currentToken.isNotEmpty) {
      try {
        await ref.read(apiClientProvider).post('/auth/logout');
      } catch (_) {
        // Proceed with local sign-out even if server token is already revoked.
      }
    }

    await _clearPersistedSession();
    ref.read(authTokenProvider.notifier).clear();
    state = const AuthState.unauthenticated();
  }

  void clearError() {
    if (state.error != null || state.fieldErrors.isNotEmpty) {
      state = state.copyWith(clearError: true);
    }
  }

  Future<void> _handleUnauthorizedEvent() async {
    if (_handlingUnauthorized) return;
    _handlingUnauthorized = true;
    try {
      await _clearPersistedSession();
      ref.read(authTokenProvider.notifier).clear();
      state = const AuthState.unauthenticated(
        error: 'Your session expired. Please sign in again.',
      );
    } finally {
      _handlingUnauthorized = false;
    }
  }

  Future<void> _persistSession({
    required String token,
    required UserModel user,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConfig.authTokenKey, token);
    await prefs.setString(AppConfig.authUserKey, jsonEncode(user.toJson()));
  }

  Future<void> _clearPersistedSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConfig.authTokenKey);
    await prefs.remove(AppConfig.authUserKey);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
