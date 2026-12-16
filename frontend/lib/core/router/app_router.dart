import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/admin_ai_models_screen.dart';
import '../../features/admin/admin_bh_form_screen.dart';
import '../../features/admin/admin_bh_list_screen.dart';
import '../../features/admin/admin_dashboard_screen.dart';
import '../../features/admin/admin_owners_screen.dart';
import '../../features/admin/admin_room_form_screen.dart';
import '../../features/admin/admin_rooms_list_screen.dart';
import '../../features/admin/admin_shell.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/owner/owner.dart';
import '../../features/profile/account_profile_screen.dart';
import '../../features/public/home_screen.dart';
import '../../features/public/map_explorer_screen.dart';
import '../../features/public/search_results_screen.dart';
import '../auth/auth_provider.dart';
import '../models/search_models.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

/// Optional initial location override (left `null` in production so Flutter Web
/// honors browser deep links & page reloads; overridable in widget tests).
final routerInitialLocationProvider = Provider<String?>((ref) => null);

/// Strict boolean parser for URL query parameters.
///
/// Only `'1'` and `'true'` (case-insensitive, trimmed) evaluate to `true`.
/// Missing values, `'0'`, `'false'`, empty strings, and unrecognized values
/// always evaluate to `false`.
bool parseStrictQueryBool(String? value) {
  if (value == null) return false;
  final normalized = value.trim().toLowerCase();
  return normalized == '1' || normalized == 'true';
}

int _parsePositiveInt(String? raw, {required int fallback}) {
  if (raw == null) return fallback;
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return fallback;
  final direct = int.tryParse(trimmed);
  if (direct != null && direct > 0) return direct;
  final asDouble = double.tryParse(trimmed);
  if (asDouble != null && asDouble > 0) return asDouble.round();
  return fallback;
}

int? _parsePositiveId(String? raw) {
  if (raw == null) return null;
  final parsed = int.tryParse(raw.trim());
  if (parsed == null || parsed <= 0) return null;
  return parsed;
}

/// Parses `/search` URL query parameters into [SearchFilters] and `fromMap`.
({SearchFilters filters, bool fromMap}) parseSearchQueryParameters(
  Map<String, String> queryParameters,
) {
  final city = (queryParameters['city'] ?? '').trim();
  final maxBudget = _parsePositiveInt(
    queryParameters['max_budget'] ?? queryParameters['budget'],
    fallback: 5000,
  ).clamp(100, 999999);
  final page = _parsePositiveInt(queryParameters['page'], fallback: 1);
  final perPage = _parsePositiveInt(
    queryParameters['per_page'],
    fallback: 10,
  ).clamp(1, 50);

  final filters = SearchFilters(
    city: city,
    maxBudget: maxBudget,
    wifi: parseStrictQueryBool(queryParameters['wifi']),
    ac: parseStrictQueryBool(queryParameters['ac']),
    bathroom: parseStrictQueryBool(queryParameters['bathroom']),
    kitchen: parseStrictQueryBool(queryParameters['kitchen']),
    parking: parseStrictQueryBool(queryParameters['parking']),
    page: page,
    perPage: perPage,
    cityOnly: parseStrictQueryBool(queryParameters['city_only']),
  );

  final fromMap = parseStrictQueryBool(queryParameters['from_map']);
  return (filters: filters, fromMap: fromMap);
}

bool _isOwnerRoutePath(String path) =>
    path == '/owner' || path.startsWith('/owner/');

bool _isAdminRoutePath(String path) =>
    path == '/admin' || path.startsWith('/admin/');

final RegExp _controlCharsRegex = RegExp(r'[\x00-\x1F\x7F]');

bool _hasUnsafeEncodedChars(Uri parsed) {
  for (final segment in parsed.pathSegments) {
    if (segment.contains('\\') ||
        segment.contains('/') ||
        _controlCharsRegex.hasMatch(segment)) {
      return true;
    }
  }
  try {
    final decodedPath = Uri.decodeComponent(parsed.path);
    if (decodedPath.contains('\\') ||
        _controlCharsRegex.hasMatch(decodedPath)) {
      return true;
    }
  } catch (_) {
    return true;
  }
  return false;
}

/// Validates and normalizes a post-authentication internal redirect target
/// (e.g. from `/auth-loading?from=...` or `/login?from=...`).
///
/// Rejects open redirects (`//evil.com`, scheme/authority URLs), backslashes,
/// ASCII control characters, path-traversal bypasses (via `Uri.normalizePath()`
/// before role prefix checks), auth-loop routes, and cross-role portals.
String? sanitizePostAuthTarget(String? rawFrom, AuthState auth) {
  if (rawFrom == null) return null;
  final trimmed = rawFrom.trim();
  if (trimmed.isEmpty) return null;
  if (!trimmed.startsWith('/') || trimmed.startsWith('//')) return null;
  if (trimmed.contains('\\') || _controlCharsRegex.hasMatch(trimmed)) {
    return null;
  }

  final parsed = Uri.tryParse(trimmed);
  if (parsed == null) return null;
  if (parsed.hasScheme || parsed.hasAuthority) return null;
  if (_hasUnsafeEncodedChars(parsed)) return null;

  final normalizedUri = parsed.normalizePath();
  final targetPath = normalizedUri.path;
  if (!targetPath.startsWith('/') || targetPath.startsWith('//')) return null;
  if (targetPath.contains('\\') || _controlCharsRegex.hasMatch(targetPath)) {
    return null;
  }
  for (final segment in normalizedUri.pathSegments) {
    if (segment == '..' || segment == '.') {
      return null;
    }
  }

  final normalizedTarget = normalizedUri.toString();

  if (targetPath == '/auth-loading' ||
      targetPath == '/login' ||
      targetPath == '/register') {
    return null;
  }

  if (targetPath == '/owner' || targetPath == '/owner/') {
    return auth.isOwner ? '/owner/dashboard' : null;
  }
  if (targetPath == '/admin' || targetPath == '/admin/') {
    return auth.isAdmin ? '/admin/dashboard' : null;
  }

  if (targetPath.startsWith('/owner/')) {
    return auth.isOwner ? normalizedTarget : null;
  }
  if (targetPath.startsWith('/admin/')) {
    return auth.isAdmin ? normalizedTarget : null;
  }

  return normalizedTarget;
}

String _buildLoginRedirectWithFrom(String? rawTarget) {
  if (rawTarget == null) return '/login';
  final target = rawTarget.trim();
  if (target.isEmpty ||
      !target.startsWith('/') ||
      target.startsWith('//') ||
      target.contains('\\') ||
      _controlCharsRegex.hasMatch(target)) {
    return '/login';
  }
  final parsed = Uri.tryParse(target);
  if (parsed == null ||
      parsed.hasScheme ||
      parsed.hasAuthority ||
      _hasUnsafeEncodedChars(parsed)) {
    return '/login';
  }
  final normalized = parsed.normalizePath();
  if (normalized.path.contains('\\') ||
      _controlCharsRegex.hasMatch(normalized.path) ||
      normalized.path == '/login' ||
      normalized.path == '/register' ||
      normalized.path == '/auth-loading') {
    return '/login';
  }
  return '/login?from=${Uri.encodeQueryComponent(target)}';
}

/// Pure, testable route guard & redirect resolver for BH FINDER.
///
/// Handles:
/// - Empty-city `/search` redirect to `/` (prevents guaranteed 422 API errors)
/// - Auth hydration deferral (`AuthStatus.initial` / `AuthStatus.loading`) on
///   protected routes (`/owner/*`, `/admin/*`) via `/auth-loading?from=...`
/// - Preserving `?from=...` across unauthenticated redirects to `/login`
/// - Role-based portal isolation (`owner` vs `admin`)
/// - Canonical bare portal redirects (`/owner` -> `/owner/dashboard`, `/admin` -> `/admin/dashboard`)
/// - Authenticated guest-route redirects (`/login`, `/register` -> safe `?from=` or role dashboard)
String? resolveAppRedirect({
  required AuthState auth,
  required Uri uri,
}) {
  final path = uri.path;
  final isOwnerPath = _isOwnerRoutePath(path);
  final isAdminPath = _isAdminRoutePath(path);
  final isProtectedPath = isOwnerPath || isAdminPath;
  final isAuthPage = path == '/login' || path == '/register';
  final isLoadingRoute = path == '/auth-loading';

  // Redirect /search cleanly to / when city query parameter is missing/empty.
  if (path == '/search') {
    final city = (uri.queryParameters['city'] ?? '').trim();
    if (city.isEmpty) {
      return '/';
    }
  }

  // Wait for SharedPreferences + /auth/me hydration before evaluating protected
  // routes so hard-refreshes never flash-redirect authenticated users to /login.
  if (auth.isInitial || auth.isLoading) {
    if (isProtectedPath) {
      return Uri(
        path: '/auth-loading',
        queryParameters: <String, String>{'from': uri.toString()},
      ).toString();
    }
    return null;
  }

  // Hydration finished while on the splash route -> proceed to intended target.
  if (isLoadingRoute) {
    if (!auth.isAuthenticated) {
      return _buildLoginRedirectWithFrom(uri.queryParameters['from']);
    }
    return sanitizePostAuthTarget(uri.queryParameters['from'], auth) ??
        auth.dashboardRoute;
  }

  // Already-authenticated users visiting /login or /register -> honor safe ?from= or role dashboard.
  if (isAuthPage && auth.isAuthenticated) {
    return sanitizePostAuthTarget(uri.queryParameters['from'], auth) ??
        auth.dashboardRoute;
  }

  // Owner Portal guard (/owner and /owner/*).
  if (isOwnerPath) {
    if (!auth.isAuthenticated) {
      return _buildLoginRedirectWithFrom(uri.toString());
    }
    if (auth.isAdmin) {
      return '/admin/dashboard';
    }
    if (!auth.isOwner) {
      return _buildLoginRedirectWithFrom(uri.toString());
    }
    if (path == '/owner' || path == '/owner/') {
      return '/owner/dashboard';
    }
    return null;
  }

  // Admin Portal guard (/admin and /admin/*).
  if (isAdminPath) {
    if (!auth.isAuthenticated) {
      return _buildLoginRedirectWithFrom(uri.toString());
    }
    if (auth.isOwner) {
      return '/owner/dashboard';
    }
    if (!auth.isAdmin) {
      return _buildLoginRedirectWithFrom(uri.toString());
    }
    if (path == '/admin' || path == '/admin/') {
      return '/admin/dashboard';
    }
    return null;
  }

  return null;
}

/// Lightweight [ChangeNotifier] bridging Riverpod [authProvider] updates into
/// `GoRouter.refreshListenable` without recreating the [GoRouter] instance.
class _AuthRouterRefreshNotifier extends ChangeNotifier {
  void refresh() {
    notifyListeners();
  }
}

/// Application-wide singleton [GoRouter] wired to Riverpod [authProvider].
final appRouterProvider = Provider<GoRouter>((ref) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(
    debugLabel: 'rootNavigator',
  );
  final ownerShellNavigatorKey = GlobalKey<NavigatorState>(
    debugLabel: 'ownerShellNavigator',
  );
  final adminShellNavigatorKey = GlobalKey<NavigatorState>(
    debugLabel: 'adminShellNavigator',
  );

  final refreshNotifier = _AuthRouterRefreshNotifier();
  ref.listen<AuthState>(authProvider, (previous, next) {
    final authChanged = previous?.status != next.status ||
        previous?.user?.id != next.user?.id ||
        previous?.user?.role != next.user?.role;
    if (authChanged) {
      refreshNotifier.refresh();
    }
  });

  final initialLocation = ref.read(routerInitialLocationProvider);

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      return resolveAppRedirect(auth: auth, uri: state.uri);
    },
    routes: <RouteBase>[
      // -----------------------------------------------------------------------
      // Public Discovery & Auth Routes
      // -----------------------------------------------------------------------
      GoRoute(
        path: '/',
        name: 'home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/search',
        name: 'search',
        builder: (context, state) {
          final parsed = parseSearchQueryParameters(state.uri.queryParameters);
          return SearchResultsScreen(
            initialFilters: parsed.filters,
            fromMap: parsed.fromMap,
          );
        },
      ),
      GoRoute(
        path: '/map',
        name: 'map',
        builder: (context, state) => const MapExplorerScreen(),
      ),
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => LoginScreen(
          from: state.uri.queryParameters['from'],
        ),
      ),
      GoRoute(
        path: '/register',
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/auth-loading',
        name: 'auth-loading',
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: const AuthHydrationScreen(),
        ),
      ),

      // Canonical bare portal entry points
      GoRoute(
        path: '/owner',
        redirect: (context, state) => '/owner/dashboard',
      ),
      GoRoute(
        path: '/admin',
        redirect: (context, state) => '/admin/dashboard',
      ),

      // -----------------------------------------------------------------------
      // Owner Portal ShellRoute (/owner/*)
      // -----------------------------------------------------------------------
      ShellRoute(
        navigatorKey: ownerShellNavigatorKey,
        builder: (context, state, child) => OwnerShell(
          currentPath: state.uri.path,
          child: child,
        ),
        routes: <RouteBase>[
          GoRoute(
            path: '/owner/dashboard',
            name: 'owner-dashboard',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const OwnerDashboardScreen(),
            ),
          ),
          GoRoute(
            path: '/owner/boarding-houses',
            name: 'owner-boarding-houses',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const OwnerBhListScreen(),
            ),
          ),
          GoRoute(
            path: '/owner/boarding-houses/new',
            name: 'owner-boarding-house-new',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const OwnerBhFormScreen(),
            ),
          ),
          GoRoute(
            path: '/owner/boarding-houses/:id/edit',
            name: 'owner-boarding-house-edit',
            pageBuilder: (context, state) {
              final id = _parsePositiveId(state.pathParameters['id']);
              return NoTransitionPage<void>(
                key: state.pageKey,
                child: id != null
                    ? OwnerBhFormScreen(boardingHouseId: id)
                    : NotFoundScreen(
                        requestedPath: state.uri.toString(),
                        embeddedInShell: true,
                        fallbackRoute: '/owner/boarding-houses',
                        fallbackLabel: 'Back to My Boarding Houses',
                      ),
              );
            },
          ),
          GoRoute(
            path: '/owner/boarding-houses/:bhId/rooms',
            name: 'owner-rooms',
            pageBuilder: (context, state) {
              final bhId = _parsePositiveId(state.pathParameters['bhId']);
              return NoTransitionPage<void>(
                key: state.pageKey,
                child: bhId != null
                    ? OwnerRoomsListScreen(boardingHouseId: bhId)
                    : NotFoundScreen(
                        requestedPath: state.uri.toString(),
                        embeddedInShell: true,
                        fallbackRoute: '/owner/boarding-houses',
                        fallbackLabel: 'Back to My Boarding Houses',
                      ),
              );
            },
          ),
          GoRoute(
            path: '/owner/boarding-houses/:bhId/rooms/new',
            name: 'owner-room-new',
            pageBuilder: (context, state) {
              final bhId = _parsePositiveId(state.pathParameters['bhId']);
              return NoTransitionPage<void>(
                key: state.pageKey,
                child: bhId != null
                    ? OwnerRoomFormScreen(boardingHouseId: bhId)
                    : NotFoundScreen(
                        requestedPath: state.uri.toString(),
                        embeddedInShell: true,
                        fallbackRoute: '/owner/boarding-houses',
                        fallbackLabel: 'Back to My Boarding Houses',
                      ),
              );
            },
          ),
          GoRoute(
            path: '/owner/rooms/:roomId/edit',
            name: 'owner-room-edit',
            pageBuilder: (context, state) {
              final roomId = _parsePositiveId(state.pathParameters['roomId']);
              return NoTransitionPage<void>(
                key: state.pageKey,
                child: roomId != null
                    ? OwnerRoomFormScreen(roomId: roomId)
                    : NotFoundScreen(
                        requestedPath: state.uri.toString(),
                        embeddedInShell: true,
                        fallbackRoute: '/owner/boarding-houses',
                        fallbackLabel: 'Back to My Boarding Houses',
                      ),
              );
            },
          ),
          GoRoute(
            path: '/owner/pricing-insights',
            name: 'owner-pricing-insights',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const OwnerPricingInsightsScreen(),
            ),
          ),
          GoRoute(
            path: '/owner/profile',
            name: 'owner-profile',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const AccountProfileScreen(),
            ),
          ),
        ],
      ),

      // -----------------------------------------------------------------------
      // Admin Portal ShellRoute (/admin/*)
      // -----------------------------------------------------------------------
      ShellRoute(
        navigatorKey: adminShellNavigatorKey,
        builder: (context, state, child) => AdminShell(
          currentPath: state.uri.path,
          child: child,
        ),
        routes: <RouteBase>[
          GoRoute(
            path: '/admin/dashboard',
            name: 'admin-dashboard',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const AdminDashboardScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/boarding-houses',
            name: 'admin-boarding-houses',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              // Keyed on full URI so ?owner_id= and ?city= filter jumps reload cleanly.
              child: AdminBhListScreen(
                key: ValueKey<String>(state.uri.toString()),
              ),
            ),
          ),
          GoRoute(
            path: '/admin/boarding-houses/new',
            name: 'admin-boarding-house-new',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const AdminBhFormScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/boarding-houses/:id/edit',
            name: 'admin-boarding-house-edit',
            pageBuilder: (context, state) {
              final id = _parsePositiveId(state.pathParameters['id']);
              return NoTransitionPage<void>(
                key: state.pageKey,
                child: id != null
                    ? AdminBhFormScreen(boardingHouseId: id)
                    : NotFoundScreen(
                        requestedPath: state.uri.toString(),
                        embeddedInShell: true,
                        fallbackRoute: '/admin/boarding-houses',
                        fallbackLabel: 'Back to Boarding Houses',
                      ),
              );
            },
          ),
          GoRoute(
            path: '/admin/rooms',
            name: 'admin-rooms',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const AdminRoomsListScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/boarding-houses/:bhId/rooms',
            name: 'admin-bh-rooms',
            pageBuilder: (context, state) {
              final bhId = _parsePositiveId(state.pathParameters['bhId']);
              return NoTransitionPage<void>(
                key: state.pageKey,
                child: bhId != null
                    ? AdminRoomsListScreen(boardingHouseId: bhId)
                    : NotFoundScreen(
                        requestedPath: state.uri.toString(),
                        embeddedInShell: true,
                        fallbackRoute: '/admin/boarding-houses',
                        fallbackLabel: 'Back to Boarding Houses',
                      ),
              );
            },
          ),
          GoRoute(
            path: '/admin/boarding-houses/:bhId/rooms/new',
            name: 'admin-room-new',
            pageBuilder: (context, state) {
              final bhId = _parsePositiveId(state.pathParameters['bhId']);
              return NoTransitionPage<void>(
                key: state.pageKey,
                child: bhId != null
                    ? AdminRoomFormScreen(boardingHouseId: bhId)
                    : NotFoundScreen(
                        requestedPath: state.uri.toString(),
                        embeddedInShell: true,
                        fallbackRoute: '/admin/boarding-houses',
                        fallbackLabel: 'Back to Boarding Houses',
                      ),
              );
            },
          ),
          GoRoute(
            path: '/admin/rooms/:roomId/edit',
            name: 'admin-room-edit',
            pageBuilder: (context, state) {
              final roomId = _parsePositiveId(state.pathParameters['roomId']);
              return NoTransitionPage<void>(
                key: state.pageKey,
                child: roomId != null
                    ? AdminRoomFormScreen(roomId: roomId)
                    : NotFoundScreen(
                        requestedPath: state.uri.toString(),
                        embeddedInShell: true,
                        fallbackRoute: '/admin/rooms',
                        fallbackLabel: 'Back to All Rooms',
                      ),
              );
            },
          ),
          GoRoute(
            path: '/admin/owners',
            name: 'admin-owners',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const AdminOwnersScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/ai-models',
            name: 'admin-ai-models',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const AdminAiModelsScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/profile',
            name: 'admin-profile',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const AccountProfileScreen(),
            ),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => NotFoundScreen(
      requestedPath: state.uri.toString(),
    ),
  );

  ref.onDispose(() {
    refreshNotifier.dispose();
    router.dispose();
  });

  return router;
});

/// Branded splash/loading view displayed briefly while restoring persisted
/// Sanctum credentials on direct loads/reloads of protected routes.
class AuthHydrationScreen extends StatelessWidget {
  const AuthHydrationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 28,
                vertical: 34,
              ),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
                boxShadow: AppShadows.card,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  // Bespoke obsidian-pine BH monogram mark
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: AppColors.primaryDark),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            'BH',
                            style: AppTypography.display(
                              20,
                              fontWeight: FontWeight.w700,
                              color: AppColors.scaffoldBackground,
                              height: 1.0,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 9,
                          child: Container(
                            width: 18,
                            height: 2,
                            decoration: BoxDecoration(
                              color: AppColors.secondary,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'BH FINDER',
                    style: AppTypography.display(
                      22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: 32,
                    height: 2,
                    decoration: BoxDecoration(
                      color: AppColors.secondary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Restoring your session...',
                    style: AppTypography.mono(
                      12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                      letterSpacing: 0.2,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Branded 404 Not Found screen rendered for unknown routes or malformed IDs.
class NotFoundScreen extends ConsumerWidget {
  const NotFoundScreen({
    super.key,
    this.requestedPath,
    this.embeddedInShell = false,
    this.fallbackRoute = '/',
    this.fallbackLabel = 'Back to Home',
  });

  final String? requestedPath;
  final bool embeddedInShell;
  final String fallbackRoute;
  final String fallbackLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final auth = ref.watch(authProvider);

    final content = Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 36),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
              boxShadow: AppShadows.card,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryLight,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.secondary.withValues(alpha: 0.28),
                    ),
                  ),
                  child: Text(
                    'ERROR 404',
                    style: AppTypography.mono(
                      11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.secondaryDark,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(
                    Icons.explore_off_outlined,
                    color: AppColors.primary,
                    size: 30,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Page Not Found',
                  style: AppTypography.display(
                    26,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'The page you are looking for does not exist or may have been moved.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textMuted,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (requestedPath != null &&
                    requestedPath!.trim().isNotEmpty) ...<Widget>[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      requestedPath!,
                      style: AppTypography.mono(
                        12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: <Widget>[
                    GradientButton(
                      label: fallbackLabel,
                      icon: Icons.home_rounded,
                      onPressed: () => context.go(fallbackRoute),
                    ),
                    if (embeddedInShell && fallbackRoute != '/')
                      OutlinedButton.icon(
                        onPressed: () => context.go('/'),
                        icon: const Icon(Icons.public_rounded, size: 17),
                        label: const Text('Back to Home'),
                      )
                    else if (auth.isAuthenticated)
                      OutlinedButton.icon(
                        onPressed: () => context.go(auth.dashboardRoute),
                        icon: const Icon(Icons.dashboard_rounded, size: 17),
                        label: Text(
                          auth.isAdmin
                              ? 'Admin Dashboard'
                              : 'Owner Dashboard',
                        ),
                      )
                    else
                      OutlinedButton.icon(
                        onPressed: () => context.go('/map'),
                        icon: const Icon(Icons.map_rounded, size: 17),
                        label: const Text('Explore Map'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (embeddedInShell) {
      return content;
    }

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: BrandNavbar(
        currentPath: '',
        onNavigate: (route) => context.go(route),
      ),
      body: content,
    );
  }
}
