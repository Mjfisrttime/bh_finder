import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bh_finder_web/core/auth/auth_provider.dart';
import 'package:bh_finder_web/core/models/models.dart';
import 'package:bh_finder_web/core/network/api_client.dart';
import 'package:bh_finder_web/core/network/api_exception.dart';
import 'package:bh_finder_web/core/theme/app_theme.dart';
import 'package:bh_finder_web/core/widgets/portal_shell.dart';
import 'package:bh_finder_web/features/admin/admin_ai_models_screen.dart';
import 'package:bh_finder_web/features/admin/admin_bh_form_screen.dart';
import 'package:bh_finder_web/features/admin/admin_repository.dart';
import 'package:bh_finder_web/features/admin/admin_room_form_screen.dart';
import 'package:bh_finder_web/features/auth/login_screen.dart';
import 'package:bh_finder_web/features/owner/owner_pricing_insights_screen.dart';
import 'package:bh_finder_web/features/owner/owner_repository.dart';
import 'package:bh_finder_web/features/owner/owner_room_form_screen.dart';
import 'package:bh_finder_web/features/public/public_repository.dart';

class _StubAuthNotifier extends AuthNotifier {
  _StubAuthNotifier(this._initialState, {this.loginResultUser});

  final AuthState _initialState;
  final UserModel? loginResultUser;

  @override
  AuthState build() => _initialState;

  @override
  Future<void> hydrate() async {}

  @override
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    if (loginResultUser != null) {
      state = AuthState.authenticated(
        user: loginResultUser!,
        token: 'stub-token',
      );
      return true;
    }
    return false;
  }
}

class _FakeAdminRepo extends AdminRepository {
  _FakeAdminRepo({
    this.createBhError,
    this.trainResult,
  }) : super(ApiClient(Dio()));

  final ApiException? createBhError;
  final TrainRunResult? trainResult;
  final List<Map<String, dynamic>> createdHouses = <Map<String, dynamic>>[];

  @override
  Future<List<AdminOwnerSummary>> getOwners() async {
    return const <AdminOwnerSummary>[
      AdminOwnerSummary(
        id: 10,
        email: 'owner@test.com',
        fullName: 'Juan Owner',
        boardingHousesCount: 1,
        roomsCount: 3,
      ),
    ];
  }

  @override
  Future<BoardingHouseModel> getBoardingHouse(int id) async {
    return BoardingHouseModel(
      id: id,
      ownerId: 10,
      name: 'Test House',
      address: '123 Main St',
      city: 'Tandag City',
      contactNumber: '09171234567',
      latitude: 9.0658,
      longitude: 126.1979,
    );
  }

  @override
  Future<BoardingHouseModel> updateBoardingHouse(
    int id,
    Map<String, dynamic> payload,
  ) async {
    if (createBhError != null) throw createBhError!;
    return getBoardingHouse(id);
  }

  @override
  Future<BoardingHouseModel> createBoardingHouse(
    Map<String, dynamic> payload,
  ) async {
    if (createBhError != null) throw createBhError!;
    createdHouses.add(payload);
    return BoardingHouseModel(
      id: 99,
      ownerId: 10,
      name: payload['name'] as String,
      address: payload['address'] as String,
      city: payload['city'] as String,
      contactNumber: payload['contact_number'] as String?,
      latitude: payload['latitude'] as double?,
      longitude: payload['longitude'] as double?,
    );
  }

  @override
  Future<AiAdminStatusResponse> getAiStatus() async {
    return const AiAdminStatusResponse(
      cities: <CityAiAdminSummary>[],
      trainingLogs: <TrainingLogEntry>[],
      totalTrainingSamples: 4,
      trainedCitiesCount: 0,
    );
  }

  @override
  Future<TrainRunResult> trainModels({
    String? city,
    bool reclassifyRooms = true,
  }) async {
    return trainResult ??
        const TrainRunResult(
          message: 'Training completed',
          citiesTrained: <String>['Tandag City'],
          roomsReclassified: 3,
          modelsTrained: 0,
          modelsSkipped: 4,
          details: <String, dynamic>{
            'models_trained': 0,
            'models_skipped': 4,
          },
          success: true,
        );
  }
}

class _FakeOwnerRepo extends OwnerRepository {
  _FakeOwnerRepo({
    this.insightsResponse,
  }) : super(ApiClient(Dio()));

  final PricingInsightsResponse? insightsResponse;
  int pricePreviewCalls = 0;

  @override
  Future<BoardingHouseModel> getBoardingHouse(int id) async {
    return BoardingHouseModel(
      id: id,
      ownerId: 2,
      name: 'Sunrise Residences',
      address: 'Rizal St',
      city: 'Tandag City',
      contactNumber: '09171234567',
      latitude: 9.0658,
      longitude: 126.1979,
    );
  }

  @override
  Future<PricePreviewResult> getPricePreview({
    required int bhId,
    int capacity = 1,
    bool hasWifi = false,
    bool hasAc = false,
    bool hasBathroom = false,
    bool hasKitchen = false,
    bool hasParking = false,
  }) async {
    pricePreviewCalls++;
    return const PricePreviewResult(
      tier: 'MID',
      tierLabel: 'STANDARD',
      price: 2500,
      minPrice: 2200,
      maxPrice: 2800,
      confidence: 'medium',
      mode: 'fallback',
      qualityScore: 3.4,
      amenityCount: 2,
      samples: 6,
      method: 'search_logs',
    );
  }

  @override
  Future<PricingInsightsResponse> getPricingInsights() async {
    return insightsResponse!;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('PortalShell Mobile Drawer Close (HIGH-6)', () {
    testWidgets('closes mobile drawer when tapping a navigation item', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final navigatedRoutes = <String>[];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(
              () => _StubAuthNotifier(
                const AuthState.authenticated(
                  user: UserModel(
                    id: 2,
                    email: 'owner@test.com',
                    fullName: 'Maria Santos',
                    role: 'owner',
                  ),
                  token: 'tok',
                ),
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: PortalShell(
              portalTitle: 'BH FINDER',
              portalSubtitle: 'Owner Portal',
              currentPath: '/owner/dashboard',
              navItems: const <PortalNavItem>[
                PortalNavItem(
                  label: 'Dashboard',
                  icon: Icons.dashboard_outlined,
                  route: '/owner/dashboard',
                ),
                PortalNavItem(
                  label: 'My Boarding Houses',
                  icon: Icons.home_work_outlined,
                  route: '/owner/boarding-houses',
                ),
              ],
              onNavigate: navigatedRoutes.add,
              child: const Center(child: Text('Body Content')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open drawer via AppBar hamburger button
      final scaffoldState = tester.state<ScaffoldState>(find.byType(Scaffold));
      expect(scaffoldState.isDrawerOpen, isFalse);

      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      expect(scaffoldState.isDrawerOpen, isTrue);
      expect(find.text('My Boarding Houses'), findsOneWidget);

      // Tap navigation item inside drawer -> must fire onNavigate AND close drawer
      await tester.tap(find.text('My Boarding Houses'));
      await tester.pumpAndSettle();

      expect(navigatedRoutes, <String>['/owner/boarding-houses']);
      expect(scaffoldState.isDrawerOpen, isFalse);
    });
  });

  group('LoginScreen Session-Expired Preservation & ?from= Redirect (HIGH-5, MEDIUM-2)', () {
    testWidgets(
      'preserves 401 session-expired error on initial render and clears on typing',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(
                () => _StubAuthNotifier(
                  const AuthState.unauthenticated(
                    error: 'Your session expired. Please sign in again.',
                  ),
                ),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const LoginScreen(),
            ),
          ),
        );
        // Pump multiple frames to confirm post-frame callbacks do NOT clear it
        await tester.pumpAndSettle();

        expect(
          find.text('Your session expired. Please sign in again.'),
          findsOneWidget,
        );

        // Typing into email field clears the error cleanly
        await tester.enterText(
          find.byType(TextFormField).first,
          'owner@test.com',
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Your session expired. Please sign in again.'),
          findsNothing,
        );
      },
    );

    testWidgets(
      'navigates to safe ?from= target after login',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final router = GoRouter(
          initialLocation: '/login?from=%2Fowner%2Fboarding-houses%2F3%2Frooms',
          routes: <RouteBase>[
            GoRoute(
              path: '/login',
              builder: (context, state) => LoginScreen(
                from: state.uri.queryParameters['from'],
              ),
            ),
            GoRoute(
              path: '/owner/dashboard',
              builder: (context, state) =>
                  const Scaffold(body: Text('Owner Dashboard Page')),
            ),
            GoRoute(
              path: '/owner/boarding-houses/:id/rooms',
              builder: (context, state) => Scaffold(
                body: Text('Rooms for BH ${state.pathParameters['id']}'),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(
                () => _StubAuthNotifier(
                  const AuthState.unauthenticated(),
                  loginResultUser: const UserModel(
                    id: 2,
                    email: 'owner@test.com',
                    fullName: 'Maria Santos',
                    role: 'owner',
                  ),
                ),
              ),
            ],
            child: MaterialApp.router(
              theme: AppTheme.lightTheme,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'owner@test.com');
        await tester.enterText(fields.at(1), 'secret123');
        await tester.tap(find.text('Sign In'));
        await tester.pumpAndSettle();

        expect(find.text('Rooms for BH 3'), findsOneWidget);
      },
    );
  });

  group('AdminBhFormScreen Validation & UX Parity (HIGH-2, MEDIUM-6, LOW-4)', () {
    testWidgets(
      'rejects hyphenated PH phone, accepts 09171234567 and +639171234567, and excludes duplicate Other city',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final fakeRepo = _FakeAdminRepo();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              adminRepositoryProvider.overrideWithValue(fakeRepo),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(body: AdminBhFormScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Hint updated to exact non-hyphenated PH format
        expect(find.text('09171234567 or +639171234567'), findsOneWidget);

        // City dropdown should NOT have both 'Other' and 'Custom city name...'
        final cityDropdown = find.byType(DropdownButtonFormField<String>);
        expect(cityDropdown, findsOneWidget);
        await tester.tap(cityDropdown);
        await tester.pumpAndSettle();
        expect(find.text('Custom city name...'), findsWidgets);
        expect(find.text('Other'), findsNothing);
        // Close dropdown by tapping Tandag City
        await tester.tap(find.text('Tandag City').last);
        await tester.pumpAndSettle();

        // Fill required fields and test hyphenated phone rejection
        final nameField = find.widgetWithText(
          TextFormField,
          'Boarding House Name *',
        );
        final addressField = find.widgetWithText(
          TextFormField,
          'Street / Complete Address *',
        );
        final contactField = find.widgetWithText(
          TextFormField,
          'Contact Number *',
        );

        await tester.enterText(nameField, 'Sunrise BH');
        await tester.enterText(addressField, 'Purok 1, Rizal St');
        await tester.enterText(contactField, '0917-123-4567');

        await tester.ensureVisible(find.text('Create Boarding House'));
        await tester.tap(find.text('Create Boarding House'));
        await tester.pumpAndSettle();

        expect(
          find.text('Use PH mobile format: 09XXXXXXXXX or +639XXXXXXXXX.'),
          findsOneWidget,
        );

        // Now enter valid 09171234567 -> phone error disappears
        await tester.enterText(contactField, '09171234567');
        await tester.tap(find.text('Create Boarding House'));
        await tester.pumpAndSettle();
        expect(
          find.text('Use PH mobile format: 09XXXXXXXXX or +639XXXXXXXXX.'),
          findsNothing,
        );

        // Now enter valid +639171234567 -> phone error still absent
        await tester.enterText(contactField, '+639171234567');
        await tester.tap(find.text('Create Boarding House'));
        await tester.pumpAndSettle();
        expect(
          find.text('Use PH mobile format: 09XXXXXXXXX or +639XXXXXXXXX.'),
          findsNothing,
        );
      },
    );

    testWidgets(
      'clears server 422 field error on AdminBhFormScreen when user edits the field',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final fakeRepo = _FakeAdminRepo(
          createBhError: const ApiException(
            statusCode: 422,
            message: 'Validation failed',
            fieldErrors: <String, List<String>>{
              'name': <String>['The boarding house name is already taken.'],
            },
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              adminRepositoryProvider.overrideWithValue(fakeRepo),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              // Edit mode pre-hydrates valid coordinates and fields
              home: const Scaffold(body: AdminBhFormScreen(boardingHouseId: 7)),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Save Changes'));
        await tester.tap(find.text('Save Changes'));
        await tester.pumpAndSettle();

        expect(
          find.text('The boarding house name is already taken.'),
          findsWidgets,
        );

        final nameField = find.widgetWithText(
          TextFormField,
          'Boarding House Name *',
        );
        await tester.enterText(nameField, 'Updated Sunrise BH');
        await tester.pumpAndSettle();

        // Inline field error cleared on edit (only banner or none left on field)
        final inputDecorator = tester.widget<InputDecorator>(
          find.descendant(
            of: nameField,
            matching: find.byType(InputDecorator),
          ),
        );
        expect(inputDecorator.decoration.errorText, isNull);
      },
    );
  });

  group('Room Form Validation & Preview Optimization (HIGH-4, MEDIUM-3, LOW-3)', () {
    testWidgets(
      'AdminRoomFormScreen validates price 100..999999, capacity 1..20, and room number regex',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final fakeRepo = _FakeAdminRepo();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              adminRepositoryProvider.overrideWithValue(fakeRepo),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(
                body: AdminRoomFormScreen(boardingHouseId: 5),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final roomNumField = find.widgetWithText(
          TextFormField,
          'Room Number *',
        );
        final priceField = find.widgetWithText(
          TextFormField,
          'Monthly Price (₱) *',
        );
        final capacityField = find.widgetWithText(
          TextFormField,
          'Capacity (Persons) *',
        );

        await tester.enterText(roomNumField, 'Room@101!');
        await tester.enterText(priceField, '50');
        await tester.enterText(capacityField, '25');

        await tester.ensureVisible(find.text('Create Room'));
        await tester.tap(find.text('Create Room'));
        await tester.pumpAndSettle();

        expect(
          find.text('Use only letters, numbers, spaces, or hyphens.'),
          findsOneWidget,
        );
        expect(
          find.text('Price must be between ₱100 and ₱999,999.'),
          findsOneWidget,
        );
        expect(find.text('Capacity must be 1 to 20.'), findsOneWidget);
      },
    );

    testWidgets(
      'OwnerRoomFormScreen formats qualityScore to 2 decimals, maps search_logs label, and skips preview on capacity change',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final fakeOwner = _FakeOwnerRepo();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ownerRepositoryProvider.overrideWithValue(fakeOwner),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(
                body: OwnerRoomFormScreen(boardingHouseId: 3),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Initial preview fetched once
        expect(fakeOwner.pricePreviewCalls, 1);
        expect(find.text('Seeker Demand Avg'), findsOneWidget);
        expect(find.text('6 samples • Score 3.40'), findsOneWidget);

        // Increase capacity via button -> should NOT schedule redundant preview call
        await tester.tap(find.byTooltip('Increase capacity'));
        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();

        expect(fakeOwner.pricePreviewCalls, 1);
      },
    );
  });

  group('ApiClient Interceptor & Envelope Meta (HIGH-5, LOW-4, MEDIUM-7)', () {
    test('ApiEnvelope preserves top-level meta', () {
      final response = Response<dynamic>(
        requestOptions: RequestOptions(path: '/rooms/search'),
        statusCode: 200,
        data: <String, dynamic>{
          'success': true,
          'message': 'OK',
          'data': <String, dynamic>{'rooms': <dynamic>[]},
          'meta': <String, dynamic>{'current_page': 2, 'total': 25},
        },
      );

      final envelope = ApiEnvelope.fromResponse(response);
      expect(envelope.success, isTrue);
      expect(envelope.meta, isNotNull);
      expect(envelope.meta!['current_page'], 2);
      expect(envelope.meta!['total'], 25);
    });

    test('dioProvider 401 interceptor ignores /auth/me and /auth/logout but broadcasts for protected endpoints', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container.read(authTokenProvider.notifier).setToken('expired-token');
      final dio = container.read(dioProvider);
      final events = <void>[];
      final sub = container.read(unauthorizedEventsProvider).stream.listen(
            events.add,
          );
      addTearDown(sub.cancel);

      // Force synthetic 401 responses without touching network
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.reject(
              DioException(
                requestOptions: options,
                response: Response<dynamic>(
                  requestOptions: options,
                  statusCode: 401,
                  data: <String, dynamic>{'message': 'Unauthenticated.'},
                ),
                type: DioExceptionType.badResponse,
              ),
              true,
            );
          },
        ),
      );

      // /auth/me and /auth/logout should NOT broadcast unauthorized events
      for (final excludedPath in const <String>[
        '/auth/me',
        '/auth/logout',
        '/auth/login',
        '/auth/register',
      ]) {
        await expectLater(dio.get<dynamic>(excludedPath), throwsA(isA<DioException>()));
      }
      await Future<void>.delayed(Duration.zero);
      expect(events, isEmpty);

      // Regular protected endpoint SHOULD broadcast unauthorized event
      await expectLater(
        dio.get<dynamic>('/owner/dashboard'),
        throwsA(isA<DioException>()),
      );
      await Future<void>.delayed(Duration.zero);
      expect(events.length, 1);
    });

    test('PublicRepository.getMapBoardingHouses forwards max_price=0 when maxPrice is 0', () async {
      Map<String, dynamic>? capturedQuery;
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            capturedQuery = options.queryParameters;
            handler.resolve(
              Response<dynamic>(
                requestOptions: options,
                statusCode: 200,
                data: <String, dynamic>{
                  'success': true,
                  'data': <String, dynamic>{
                    'boarding_houses': <dynamic>[],
                    'cities': <String>[],
                    'price_bounds': <String, dynamic>{'min': 0, 'max': 5000},
                  },
                },
              ),
            );
          },
        ),
      );

      final repo = PublicRepository(ApiClient(dio));
      await repo.getMapBoardingHouses(maxPrice: 0);

      expect(capturedQuery, isNotNull);
      expect(capturedQuery!['max_price'], 0);
    });
  });

  group('Owner Pricing Insights & Admin AI Console (MEDIUM-1, MEDIUM-3, MEDIUM-4)', () {
    testWidgets(
      'OwnerPricingInsightsScreen shows totalSamples/tierSampleCounts when untrained and neutral UI for unknown price_status',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final insights = PricingInsightsResponse.fromJson(<String, dynamic>{
          'boarding_houses': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 1,
              'name': 'Bayview BH',
              'city': 'Tandag City',
              'address': 'Mabua St',
              'rooms': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': 11,
                  'room_number': '101',
                  'current_price': 2500,
                  'recommended_price': 2500,
                  'min_price': 2000,
                  'max_price': 3000,
                  'price_status': 'unknown',
                  'tier': 'LOW',
                  'method': 'baseline',
                  'mode': 'fallback',
                  'samples': 0,
                  'capacity': 1,
                  'status': 'available',
                },
              ],
            },
          ],
          'cities_analysis': <String, dynamic>{},
          'model_status': <String, dynamic>{
            'Tandag City': <String, dynamic>{
              'city': 'Tandag City',
              'total_samples': 14,
              'is_trained': false,
              'legacy_model': <String, dynamic>{
                'is_trained': false,
                'training_samples': 0,
              },
              'tiered_models': <String, dynamic>{
                'LOW': <String, dynamic>{
                  'is_trained': false,
                  'training_samples': 0,
                },
                'MID': <String, dynamic>{
                  'is_trained': false,
                  'training_samples': 0,
                },
                'HIGH': <String, dynamic>{
                  'is_trained': false,
                  'training_samples': 0,
                },
              },
              'tier_sample_counts': <String, dynamic>{
                'LOW': 5,
                'MID': 6,
                'HIGH': 3,
              },
            },
          },
        });

        final fakeOwner = _FakeOwnerRepo(insightsResponse: insights);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ownerRepositoryProvider.overrideWithValue(fakeOwner),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(body: OwnerPricingInsightsScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Untrained model health chips display real available counts, NOT 0
        expect(find.text('Legacy: 14'), findsOneWidget);
        expect(find.text('LOW: 5'), findsOneWidget);
        expect(find.text('MID: 6'), findsOneWidget);
        expect(find.text('HIGH: 3'), findsOneWidget);

        // Baseline method label & neutral unknown status badge
        expect(find.text('Baseline Estimate (0 samples)'), findsOneWidget);
        expect(find.text('Pricing benchmark unavailable'), findsOneWidget);
      },
    );

    testWidgets(
      'AdminAiModelsScreen parses models_trained/models_skipped and shows amber warning when 0 models trained',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        // Verify JSON parsing first
        final parsed = TrainRunResult.fromJson(<String, dynamic>{
          'message': 'Completed',
          'cities_trained': <String>['Tandag City'],
          'rooms_reclassified': 4,
          'models_trained': 0,
          'models_skipped': 4,
        });
        expect(parsed.modelsTrained, 0);
        expect(parsed.modelsSkipped, 4);
        expect(parsed.hasTrainedModels, isFalse);

        final fakeAdmin = _FakeAdminRepo(trainResult: parsed);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              adminRepositoryProvider.overrideWithValue(fakeAdmin),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(body: AdminAiModelsScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Train All Cities'));
        await tester.pumpAndSettle();

        expect(
          find.text('No models trained — skipped due to sample thresholds'),
          findsOneWidget,
        );
        expect(find.text('Models Trained: 0'), findsOneWidget);
        expect(find.text('Skipped: 4'), findsOneWidget);
        expect(find.text('Checked: Tandag City'), findsOneWidget);
        expect(find.text('Trained: Tandag City'), findsNothing);
      },
    );
  });
}
