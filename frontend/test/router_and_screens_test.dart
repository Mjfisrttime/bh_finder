import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bh_finder_web/core/auth/auth_provider.dart';
import 'package:bh_finder_web/core/models/models.dart';
import 'package:bh_finder_web/core/network/api_client.dart';
import 'package:bh_finder_web/core/router/app_router.dart';
import 'package:bh_finder_web/features/admin/admin_repository.dart';
import 'package:bh_finder_web/features/owner/owner_repository.dart';
import 'package:bh_finder_web/features/public/public_repository.dart';
import 'package:bh_finder_web/main.dart';

class _TestAuthNotifier extends AuthNotifier {
  _TestAuthNotifier(this._initialState);

  final AuthState _initialState;

  @override
  AuthState build() => _initialState;

  void setAuthState(AuthState nextState) {
    state = nextState;
  }

  @override
  Future<void> hydrate() async {}
}

class _FakePublicRepository extends PublicRepository {
  _FakePublicRepository() : super(ApiClient(Dio()));

  final List<SearchFilters> recordedSearches = <SearchFilters>[];

  @override
  Future<CitiesResponse> getCities() async {
    return const CitiesResponse(
      cities: <String>['Tandag City', 'San Miguel', 'Bislig City'],
      cityStats: <CityStat>[
        CityStat(
          city: 'Tandag City',
          boardingHouseCount: 5,
          availableRoomCount: 14,
        ),
        CityStat(
          city: 'San Miguel',
          boardingHouseCount: 3,
          availableRoomCount: 8,
        ),
      ],
    );
  }

  @override
  Future<SearchResponse> searchRooms(SearchFilters filters) async {
    recordedSearches.add(filters);
    return SearchResponse(
      rooms: const <RoomSearchResult>[],
      mapMarkers: const <RoomSearchResult>[],
      appliedFilters: filters,
      meta: SearchMeta(
        currentPage: filters.page,
        perPage: filters.perPage,
        total: 0,
        lastPage: 1,
      ),
    );
  }
}

class _FakeOwnerRepository extends OwnerRepository {
  _FakeOwnerRepository() : super(ApiClient(Dio()));

  @override
  Future<OwnerDashboardData> getDashboard() async {
    return const OwnerDashboardData(
      totalBh: 2,
      totalRooms: 8,
      availableRooms: 5,
      occupiedRooms: 3,
      avgPrice: 3200,
      occupancyRate: 37.5,
    );
  }
}

class _FakeAdminRepository extends AdminRepository {
  _FakeAdminRepository() : super(ApiClient(Dio()));

  final List<int?> recordedOwnerFilterIds = <int?>[];

  @override
  Future<AdminDashboardData> getDashboard() async {
    return const AdminDashboardData(
      totalBh: 10,
      totalRooms: 45,
      availableRooms: 20,
      occupiedRooms: 25,
      totalOwners: 6,
      occupancyRate: 55.6,
      totalSearches: 120,
      totalTrainingSamples: 300,
      trainedCities: 3,
    );
  }

  @override
  Future<List<AdminOwnerSummary>> getOwners() async {
    return const <AdminOwnerSummary>[
      AdminOwnerSummary(
        id: 10,
        email: 'owner10@test.com',
        fullName: 'Owner Ten',
        boardingHousesCount: 2,
        roomsCount: 6,
      ),
      AdminOwnerSummary(
        id: 22,
        email: 'owner22@test.com',
        fullName: 'Owner TwentyTwo',
        boardingHousesCount: 1,
        roomsCount: 4,
      ),
    ];
  }

  @override
  Future<List<BoardingHouseModel>> getBoardingHouses({
    String? search,
    String? city,
    int? ownerId,
  }) async {
    recordedOwnerFilterIds.add(ownerId);
    return const <BoardingHouseModel>[];
  }
}

const UserModel _ownerUser = UserModel(
  id: 2,
  email: 'owner@bhfinder.test',
  fullName: 'Maria Santos',
  role: 'owner',
);

const UserModel _adminUser = UserModel(
  id: 1,
  email: 'admin@bhfinder.test',
  fullName: 'System Admin',
  role: 'admin',
);

void _configureDesktopViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('Strict Search Query Parameter Parsing', () {
    test('parseStrictQueryBool only accepts 1 and true (case-insensitive)', () {
      expect(parseStrictQueryBool('1'), isTrue);
      expect(parseStrictQueryBool('true'), isTrue);
      expect(parseStrictQueryBool('TRUE'), isTrue);
      expect(parseStrictQueryBool(' 1 '), isTrue);

      expect(parseStrictQueryBool('0'), isFalse);
      expect(parseStrictQueryBool('false'), isFalse);
      expect(parseStrictQueryBool('FALSE'), isFalse);
      expect(parseStrictQueryBool(''), isFalse);
      expect(parseStrictQueryBool(null), isFalse);
      expect(parseStrictQueryBool('yes'), isFalse);
      expect(parseStrictQueryBool('2'), isFalse);
    });

    test('parses /search?city=San+Miguel&wifi=0&ac=1 strictly', () {
      final uri = Uri.parse('/search?city=San+Miguel&wifi=0&ac=1');
      final parsed = parseSearchQueryParameters(uri.queryParameters);

      expect(parsed.filters.city, 'San Miguel');
      expect(parsed.filters.maxBudget, 5000);
      expect(parsed.filters.wifi, isFalse);
      expect(parsed.filters.ac, isTrue);
      expect(parsed.filters.bathroom, isFalse);
      expect(parsed.filters.kitchen, isFalse);
      expect(parsed.filters.parking, isFalse);
      expect(parsed.filters.page, 1);
      expect(parsed.filters.cityOnly, isFalse);
      expect(parsed.fromMap, isFalse);
    });

    test('parses all query params and safely falls back on invalid numbers', () {
      final uri = Uri.parse(
        '/search?city=Tandag+City&max_budget=3500&wifi=true&ac=0'
        '&bathroom=1&kitchen=false&parking=1&page=3&city_only=1&from_map=true',
      );
      final parsed = parseSearchQueryParameters(uri.queryParameters);

      expect(parsed.filters.city, 'Tandag City');
      expect(parsed.filters.maxBudget, 3500);
      expect(parsed.filters.wifi, isTrue);
      expect(parsed.filters.ac, isFalse);
      expect(parsed.filters.bathroom, isTrue);
      expect(parsed.filters.kitchen, isFalse);
      expect(parsed.filters.parking, isTrue);
      expect(parsed.filters.page, 3);
      expect(parsed.filters.cityOnly, isTrue);
      expect(parsed.fromMap, isTrue);

      final invalidUri = Uri.parse('/search?max_budget=-20&page=abc');
      final fallbackParsed =
          parseSearchQueryParameters(invalidUri.queryParameters);
      expect(fallbackParsed.filters.maxBudget, 5000);
      expect(fallbackParsed.filters.page, 1);

      // Clamps max_budget to 100..999999
      final lowBudget = parseSearchQueryParameters(
        Uri.parse('/search?city=Tandag&max_budget=50').queryParameters,
      );
      expect(lowBudget.filters.maxBudget, 100);

      final highBudget = parseSearchQueryParameters(
        Uri.parse('/search?city=Tandag&max_budget=5000000').queryParameters,
      );
      expect(highBudget.filters.maxBudget, 999999);
    });
  });

  group('Role-Based Redirect & Hydration Guards (resolveAppRedirect)', () {
    test('defers protected routes to /auth-loading while AuthStatus.initial', () {
      const initial = AuthState.initial();
      expect(
        resolveAppRedirect(
          auth: initial,
          uri: Uri.parse('/owner/boarding-houses/3/rooms'),
        ),
        '/auth-loading?from=%2Fowner%2Fboarding-houses%2F3%2Frooms',
      );
      expect(
        resolveAppRedirect(
          auth: initial,
          uri: Uri.parse('/admin/boarding-houses?owner_id=5'),
        ),
        '/auth-loading?from=%2Fadmin%2Fboarding-houses%3Fowner_id%3D5',
      );
      // Public & auth routes remain immediately visible during hydration.
      expect(resolveAppRedirect(auth: initial, uri: Uri.parse('/')), isNull);
      expect(
        resolveAppRedirect(auth: initial, uri: Uri.parse('/login')),
        isNull,
      );
    });

    test('resolves /auth-loading post-hydration safely by role', () {
      final ownerAuth = const AuthState.authenticated(
        user: _ownerUser,
        token: 'owner-tok',
      );
      final adminAuth = const AuthState.authenticated(
        user: _adminUser,
        token: 'admin-tok',
      );
      const guestAuth = AuthState.unauthenticated();

      final ownerFrom = Uri.parse(
        '/auth-loading?from=%2Fowner%2Fboarding-houses%2F3%2Frooms',
      );
      expect(
        resolveAppRedirect(auth: ownerAuth, uri: ownerFrom),
        '/owner/boarding-houses/3/rooms',
      );
      expect(
        resolveAppRedirect(auth: adminAuth, uri: ownerFrom),
        '/admin/dashboard',
      );
      expect(
        resolveAppRedirect(auth: guestAuth, uri: ownerFrom),
        '/login?from=%2Fowner%2Fboarding-houses%2F3%2Frooms',
      );

      // Rejects protocol-relative external redirect attempts.
      expect(
        resolveAppRedirect(
          auth: ownerAuth,
          uri: Uri.parse('/auth-loading?from=%2F%2Fevil.example'),
        ),
        '/owner/dashboard',
      );
    });

    test('sanitizePostAuthTarget rejects backslashes, control chars, schemes, and path traversal', () {
      const ownerAuth = AuthState.authenticated(
        user: _ownerUser,
        token: 'owner-tok',
      );
      const adminAuth = AuthState.authenticated(
        user: _adminUser,
        token: 'admin-tok',
      );

      // Backslash smuggling rejected
      expect(sanitizePostAuthTarget(r'/\evil.example', ownerAuth), isNull);
      expect(sanitizePostAuthTarget(r'/owner\dashboard', ownerAuth), isNull);
      expect(sanitizePostAuthTarget('/%5cevil.example', ownerAuth), isNull);

      // Control characters rejected
      expect(
        sanitizePostAuthTarget('/owner/dashboard\r\nSet-Cookie:x=1', ownerAuth),
        isNull,
      );
      expect(sanitizePostAuthTarget('/owner/dashboard%00', ownerAuth), isNull);

      // Scheme / authority rejected
      expect(
        sanitizePostAuthTarget('https://evil.example/owner/dashboard', ownerAuth),
        isNull,
      );
      expect(sanitizePostAuthTarget('//evil.example', ownerAuth), isNull);

      // Path traversal normalized before role prefix check
      expect(
        sanitizePostAuthTarget('/owner/../admin/dashboard', ownerAuth),
        isNull,
      );
      expect(
        sanitizePostAuthTarget('/owner/%2e%2e/admin/dashboard', ownerAuth),
        isNull,
      );
      expect(
        sanitizePostAuthTarget('/admin/../owner/dashboard', adminAuth),
        isNull,
      );

      // Auth loop routes rejected (caller falls back to dashboard)
      expect(sanitizePostAuthTarget('/login', ownerAuth), isNull);
      expect(sanitizePostAuthTarget('/register', ownerAuth), isNull);
      expect(sanitizePostAuthTarget('/auth-loading', ownerAuth), isNull);

      // Valid targets allowed and normalized
      expect(
        sanitizePostAuthTarget('/owner/boarding-houses/3/rooms', ownerAuth),
        '/owner/boarding-houses/3/rooms',
      );
      expect(
        sanitizePostAuthTarget('/owner', ownerAuth),
        '/owner/dashboard',
      );
      expect(
        sanitizePostAuthTarget('/admin/boarding-houses?owner_id=5', adminAuth),
        '/admin/boarding-houses?owner_id=5',
      );
    });

    test('redirects /search with missing or empty city to /', () {
      const guest = AuthState.unauthenticated();
      const initial = AuthState.initial();

      expect(resolveAppRedirect(auth: guest, uri: Uri.parse('/search')), '/');
      expect(
        resolveAppRedirect(auth: guest, uri: Uri.parse('/search?city=')),
        '/',
      );
      expect(
        resolveAppRedirect(auth: guest, uri: Uri.parse('/search?city=%20%20')),
        '/',
      );
      expect(resolveAppRedirect(auth: initial, uri: Uri.parse('/search')), '/');
      expect(
        resolveAppRedirect(
          auth: guest,
          uri: Uri.parse('/search?city=Tandag+City'),
        ),
        isNull,
      );
    });

    test('enforces owner/admin/guest redirect rules', () {
      const guest = AuthState.unauthenticated();
      const owner = AuthState.authenticated(user: _ownerUser, token: 'tok-o');
      const admin = AuthState.authenticated(user: _adminUser, token: 'tok-a');

      // Guest -> /login?from=... on all protected paths
      expect(
        resolveAppRedirect(auth: guest, uri: Uri.parse('/owner')),
        '/login?from=%2Fowner',
      );
      expect(
        resolveAppRedirect(auth: guest, uri: Uri.parse('/owner/dashboard')),
        '/login?from=%2Fowner%2Fdashboard',
      );
      expect(
        resolveAppRedirect(auth: guest, uri: Uri.parse('/admin')),
        '/login?from=%2Fadmin',
      );
      expect(
        resolveAppRedirect(auth: guest, uri: Uri.parse('/admin/dashboard')),
        '/login?from=%2Fadmin%2Fdashboard',
      );

      // Authenticated user on /login?from=... honors safe deep link
      expect(
        resolveAppRedirect(
          auth: owner,
          uri: Uri.parse('/login?from=%2Fowner%2Fboarding-houses%2F3%2Frooms'),
        ),
        '/owner/boarding-houses/3/rooms',
      );
      expect(
        resolveAppRedirect(
          auth: owner,
          uri: Uri.parse('/login?from=%2Fowner%2F..%2Fadmin%2Fdashboard'),
        ),
        '/owner/dashboard',
      );

      // Owner role isolation & canonical redirects
      expect(
        resolveAppRedirect(auth: owner, uri: Uri.parse('/owner')),
        '/owner/dashboard',
      );
      expect(
        resolveAppRedirect(auth: owner, uri: Uri.parse('/owner/dashboard')),
        isNull,
      );
      expect(
        resolveAppRedirect(auth: owner, uri: Uri.parse('/admin/dashboard')),
        '/owner/dashboard',
      );
      expect(
        resolveAppRedirect(auth: owner, uri: Uri.parse('/login')),
        '/owner/dashboard',
      );
      expect(
        resolveAppRedirect(auth: owner, uri: Uri.parse('/register')),
        '/owner/dashboard',
      );

      // Admin role isolation & canonical redirects
      expect(
        resolveAppRedirect(auth: admin, uri: Uri.parse('/admin')),
        '/admin/dashboard',
      );
      expect(
        resolveAppRedirect(auth: admin, uri: Uri.parse('/admin/dashboard')),
        isNull,
      );
      expect(
        resolveAppRedirect(auth: admin, uri: Uri.parse('/owner/dashboard')),
        '/admin/dashboard',
      );
      expect(
        resolveAppRedirect(auth: admin, uri: Uri.parse('/login')),
        '/admin/dashboard',
      );
      expect(
        resolveAppRedirect(auth: admin, uri: Uri.parse('/register')),
        '/admin/dashboard',
      );
    });
  });

  group('Full App Integration & GoRouter Navigation', () {
    testWidgets('boots on / showing HomeScreen hero and search controls', (
      WidgetTester tester,
    ) async {
      _configureDesktopViewport(tester);
      final fakePublic = _FakePublicRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            publicRepositoryProvider.overrideWithValue(fakePublic),
          ],
          child: const BhFinderApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Find Your Perfect Boarding House'), findsOneWidget);
      expect(find.text('Smart Room Search'), findsOneWidget);
      expect(find.text('Maximum Monthly Budget'), findsOneWidget);
      expect(find.text('Select City'), findsOneWidget);
      expect(find.text('Find My Room'), findsOneWidget);
      expect(find.text('Browse All on Map'), findsOneWidget);
    });

    testWidgets('navigating to /login and /register renders auth forms', (
      WidgetTester tester,
    ) async {
      _configureDesktopViewport(tester);
      final fakePublic = _FakePublicRepository();
      final container = ProviderContainer(
        overrides: [
          publicRepositoryProvider.overrideWithValue(fakePublic),
          authProvider.overrideWith(
            () => _TestAuthNotifier(const AuthState.unauthenticated()),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const BhFinderApp(autoHydrate: false),
        ),
      );
      await tester.pumpAndSettle();

      final router = container.read(appRouterProvider);
      router.go('/login');
      await tester.pumpAndSettle();

      expect(find.text('Welcome Back'), findsOneWidget);
      expect(find.text('Email Address'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);

      router.go('/register');
      await tester.pumpAndSettle();

      expect(find.text('Register as Owner'), findsOneWidget);
      expect(find.text('Full Name'), findsOneWidget);
      expect(find.text('Confirm Password'), findsOneWidget);
      expect(find.text('Create Owner Account'), findsOneWidget);
    });

    testWidgets(
      'redirects unauthenticated /owner/dashboard to /login?from=... after hydration',
      (WidgetTester tester) async {
        _configureDesktopViewport(tester);
        final fakePublic = _FakePublicRepository();
        final container = ProviderContainer(
          overrides: [
            publicRepositoryProvider.overrideWithValue(fakePublic),
            routerInitialLocationProvider.overrideWithValue(
              '/owner/dashboard',
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const BhFinderApp(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Welcome Back'), findsOneWidget);
        expect(find.text('Sign In'), findsOneWidget);
        final uri = container
            .read(appRouterProvider)
            .routerDelegate
            .currentConfiguration
            .uri;
        expect(uri.path, '/login');
        expect(uri.queryParameters['from'], '/owner/dashboard');
      },
    );

    testWidgets(
      '/search with empty city redirects cleanly to / without issuing API search',
      (WidgetTester tester) async {
        _configureDesktopViewport(tester);
        final fakePublic = _FakePublicRepository();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              publicRepositoryProvider.overrideWithValue(fakePublic),
              authProvider.overrideWith(
                () => _TestAuthNotifier(const AuthState.unauthenticated()),
              ),
              routerInitialLocationProvider.overrideWithValue('/search?city='),
            ],
            child: const BhFinderApp(autoHydrate: false),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Find Your Perfect Boarding House'), findsOneWidget);
        expect(fakePublic.recordedSearches, isEmpty);
      },
    );

    testWidgets(
      'redirects unauthenticated /admin/dashboard to /login',
      (WidgetTester tester) async {
        _configureDesktopViewport(tester);
        final fakePublic = _FakePublicRepository();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              publicRepositoryProvider.overrideWithValue(fakePublic),
              authProvider.overrideWith(
                () => _TestAuthNotifier(const AuthState.unauthenticated()),
              ),
              routerInitialLocationProvider.overrideWithValue(
                '/admin/dashboard',
              ),
            ],
            child: const BhFinderApp(autoHydrate: false),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Welcome Back'), findsOneWidget);
        expect(find.text('Sign In'), findsOneWidget);
      },
    );

    testWidgets(
      'waits on AuthHydrationScreen during AuthStatus.initial then restores protected route',
      (WidgetTester tester) async {
        _configureDesktopViewport(tester);
        final authNotifier = _TestAuthNotifier(const AuthState.initial());
        final container = ProviderContainer(
          overrides: [
            authProvider.overrideWith(() => authNotifier),
            ownerRepositoryProvider.overrideWithValue(_FakeOwnerRepository()),
            routerInitialLocationProvider.overrideWithValue('/owner/dashboard'),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const BhFinderApp(autoHydrate: false),
          ),
        );
        await tester.pump();

        // Shows branded splash rather than flashing /login before SharedPreferences loads.
        expect(find.text('Restoring your session...'), findsOneWidget);
        expect(find.text('Welcome Back'), findsNothing);

        final routerBefore = container.read(appRouterProvider);

        // Simulate successful hydration as owner.
        authNotifier.setAuthState(
          const AuthState.authenticated(user: _ownerUser, token: 'tok-owner'),
        );
        await tester.pumpAndSettle();

        // Same GoRouter instance was preserved via refreshListenable.
        expect(identical(routerBefore, container.read(appRouterProvider)), isTrue);
        expect(find.text('Owner Dashboard'), findsWidgets);
        expect(find.text('Owner Portal'), findsOneWidget);
      },
    );

    testWidgets(
      'redirects authenticated owner away from /admin/dashboard to /owner/dashboard',
      (WidgetTester tester) async {
        _configureDesktopViewport(tester);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(
                () => _TestAuthNotifier(
                  const AuthState.authenticated(
                    user: _ownerUser,
                    token: 'tok-o',
                  ),
                ),
              ),
              ownerRepositoryProvider.overrideWithValue(_FakeOwnerRepository()),
              routerInitialLocationProvider.overrideWithValue(
                '/admin/dashboard',
              ),
            ],
            child: const BhFinderApp(autoHydrate: false),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Owner Portal'), findsOneWidget);
      },
    );

    testWidgets(
      'redirects authenticated admin away from /owner/dashboard to /admin/dashboard',
      (WidgetTester tester) async {
        _configureDesktopViewport(tester);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(
                () => _TestAuthNotifier(
                  const AuthState.authenticated(
                    user: _adminUser,
                    token: 'tok-a',
                  ),
                ),
              ),
              adminRepositoryProvider.overrideWithValue(_FakeAdminRepository()),
              routerInitialLocationProvider.overrideWithValue(
                '/owner/dashboard',
              ),
            ],
            child: const BhFinderApp(autoHydrate: false),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Admin Portal'), findsOneWidget);
      },
    );

    testWidgets(
      '/search parses wifi=0&ac=1 strictly and reloads when query params update',
      (WidgetTester tester) async {
        _configureDesktopViewport(tester);
        final fakePublic = _FakePublicRepository();
        final container = ProviderContainer(
          overrides: [
            publicRepositoryProvider.overrideWithValue(fakePublic),
            authProvider.overrideWith(
              () => _TestAuthNotifier(const AuthState.unauthenticated()),
            ),
            routerInitialLocationProvider.overrideWithValue(
              '/search?city=San+Miguel&wifi=0&ac=1&max_budget=4000&page=1',
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const BhFinderApp(autoHydrate: false),
          ),
        );
        await tester.pumpAndSettle();

        expect(fakePublic.recordedSearches.length, 1);
        final first = fakePublic.recordedSearches.first;
        expect(first.city, 'San Miguel');
        expect(first.maxBudget, 4000);
        expect(first.wifi, isFalse);
        expect(first.ac, isTrue);
        expect(first.page, 1);
        expect(first.cityOnly, isFalse);

        expect(find.text('San Miguel'), findsOneWidget);
        expect(find.text('AC'), findsOneWidget);
        expect(find.text('WiFi'), findsNothing);

        // Navigating to page=2 with city_only=1 reloads SearchResultsScreen.
        container.read(appRouterProvider).go(
              '/search?city=San+Miguel&wifi=0&ac=1&max_budget=4000&page=2&city_only=1&from_map=1',
            );
        await tester.pumpAndSettle();

        expect(fakePublic.recordedSearches.length, 2);
        final second = fakePublic.recordedSearches.last;
        expect(second.page, 2);
        expect(second.cityOnly, isTrue);
        expect(second.wifi, isFalse);
        expect(second.ac, isTrue);
        expect(find.text('Results filtered from map selection'), findsOneWidget);
      },
    );

    testWidgets(
      '/admin/boarding-houses reloads when ?owner_id query changes',
      (WidgetTester tester) async {
        _configureDesktopViewport(tester);
        final fakeAdmin = _FakeAdminRepository();
        final container = ProviderContainer(
          overrides: [
            adminRepositoryProvider.overrideWithValue(fakeAdmin),
            authProvider.overrideWith(
              () => _TestAuthNotifier(
                const AuthState.authenticated(
                  user: _adminUser,
                  token: 'tok-admin',
                ),
              ),
            ),
            routerInitialLocationProvider.overrideWithValue(
              '/admin/boarding-houses?owner_id=10',
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const BhFinderApp(autoHydrate: false),
          ),
        );
        await tester.pumpAndSettle();

        expect(fakeAdmin.recordedOwnerFilterIds, contains(10));

        container.read(appRouterProvider).go(
              '/admin/boarding-houses?owner_id=22',
            );
        await tester.pumpAndSettle();

        expect(fakeAdmin.recordedOwnerFilterIds.last, 22);
      },
    );

    testWidgets('unknown route renders branded 404 screen with Back to Home', (
      WidgetTester tester,
    ) async {
      _configureDesktopViewport(tester);
      final fakePublic = _FakePublicRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            publicRepositoryProvider.overrideWithValue(fakePublic),
            authProvider.overrideWith(
              () => _TestAuthNotifier(const AuthState.unauthenticated()),
            ),
            routerInitialLocationProvider.overrideWithValue('/unknown/page-xyz'),
          ],
          child: const BhFinderApp(autoHydrate: false),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ERROR 404'), findsOneWidget);
      expect(find.text('Page Not Found'), findsOneWidget);
      expect(find.text('/unknown/page-xyz'), findsOneWidget);
      expect(find.text('Back to Home'), findsOneWidget);

      await tester.tap(find.text('Back to Home'));
      await tester.pumpAndSettle();

      expect(find.text('Find Your Perfect Boarding House'), findsOneWidget);
    });
  });
}
