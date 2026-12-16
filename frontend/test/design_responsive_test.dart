import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bh_finder_web/core/auth/auth_provider.dart';
import 'package:bh_finder_web/core/models/models.dart';
import 'package:bh_finder_web/core/network/api_client.dart';
import 'package:bh_finder_web/core/router/app_router.dart';
import 'package:bh_finder_web/core/theme/app_theme.dart';
import 'package:bh_finder_web/core/widgets/brand_navbar.dart';
import 'package:bh_finder_web/features/admin/admin_ai_models_screen.dart';
import 'package:bh_finder_web/features/admin/admin_repository.dart';
import 'package:bh_finder_web/features/admin/admin_room_form_screen.dart';
import 'package:bh_finder_web/features/admin/admin_shell.dart';
import 'package:bh_finder_web/features/auth/login_screen.dart';
import 'package:bh_finder_web/features/auth/register_screen.dart';
import 'package:bh_finder_web/features/owner/owner_dashboard_screen.dart';
import 'package:bh_finder_web/features/owner/owner_pricing_insights_screen.dart';
import 'package:bh_finder_web/features/owner/owner_repository.dart';
import 'package:bh_finder_web/features/owner/owner_shell.dart';
import 'package:bh_finder_web/features/public/home_screen.dart';
import 'package:bh_finder_web/features/public/public_repository.dart';

const Size _mobileSize = Size(375, 812);
const Size _tabletSize = Size(820, 1180);
const Size _desktopSize = Size(1440, 900);

const UserModel _longNameAdmin = UserModel(
  id: 1,
  email: 'admin.longname@bhfinder.test',
  fullName: 'Administrator Long Name',
  role: 'admin',
);

const UserModel _ownerUser = UserModel(
  id: 2,
  email: 'maria.santos@bhfinder.test',
  fullName: 'Maria Clara Santos-Dela Cruz',
  role: 'owner',
);

class _StubAuthNotifier extends AuthNotifier {
  _StubAuthNotifier(this._initialState);

  final AuthState _initialState;

  @override
  AuthState build() => _initialState;

  @override
  Future<void> hydrate() async {}
}

class _FakePublicRepo extends PublicRepository {
  _FakePublicRepo() : super(ApiClient(Dio()));

  @override
  Future<CitiesResponse> getCities() async {
    return const CitiesResponse(
      cities: <String>['Tandag City', 'San Miguel', 'Bislig City', 'Cantilan'],
      cityStats: <CityStat>[
        CityStat(
          city: 'Tandag City',
          boardingHouseCount: 8,
          availableRoomCount: 24,
        ),
        CityStat(
          city: 'San Miguel',
          boardingHouseCount: 5,
          availableRoomCount: 14,
        ),
        CityStat(
          city: 'Bislig City',
          boardingHouseCount: 4,
          availableRoomCount: 11,
        ),
      ],
    );
  }
}

class _FakeOwnerRepo extends OwnerRepository {
  _FakeOwnerRepo() : super(ApiClient(Dio()));

  @override
  Future<OwnerDashboardData> getDashboard() async {
    return const OwnerDashboardData(
      totalBh: 3,
      totalRooms: 18,
      availableRooms: 11,
      occupiedRooms: 7,
      avgPrice: 3450,
      occupancyRate: 38.9,
      user: _ownerUser,
      recentBoardingHouses: <BoardingHouseModel>[
        BoardingHouseModel(
          id: 1,
          ownerId: 2,
          name: 'Bayview Residences & Student Suites Wing A',
          address:
              'Purok 7-B, National Highway Corner Bonifacio Extension, Barangay Bag-ong Lungsod',
          city: 'Tandag City',
          contactNumber: '09171234567',
          latitude: 9.0783,
          longitude: 126.1986,
          roomsCount: 10,
          availableRoomsCount: 6,
        ),
        BoardingHouseModel(
          id: 2,
          ownerId: 2,
          name: 'Pacific Breeze Dormitory',
          address: 'Donasco St., Mabua, Tandag City',
          city: 'Tandag City',
          contactNumber: '09189876543',
          latitude: 9.0811,
          longitude: 126.1950,
          roomsCount: 8,
          availableRoomsCount: 5,
        ),
      ],
    );
  }

  @override
  Future<PricingInsightsResponse> getPricingInsights() async {
    return PricingInsightsResponse.fromJson(<String, dynamic>{
      'boarding_houses': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 1,
          'name': 'Bayview Architectural Boarding Residences & Annex',
          'city': 'Tandag City',
          'address':
              'Purok 7-B, National Highway Corner Andres Bonifacio Extension, Barangay Bag-ong Lungsod, Tandag City, Surigao del Sur 8300',
          'rooms': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 101,
              'room_number': '101-A',
              'current_price': 2800,
              'recommended_price': 2750,
              'min_price': 2450,
              'max_price': 3050,
              'price_status': 'optimal',
              'tier': 'MID',
              'method': 'tiered_ml',
              'mode': 'tiered_ml',
              'confidence': 'high',
              'samples': 42,
              'quality_score': 3.75,
              'capacity': 2,
              'status': 'available',
              'has_wifi': true,
              'has_ac': true,
              'has_bathroom': true,
              'has_kitchen': false,
              'has_parking': true,
            },
            <String, dynamic>{
              'id': 102,
              'room_number': '204-Deluxe',
              'current_price': 4800,
              'recommended_price': 3900,
              'min_price': 3500,
              'max_price': 4300,
              'price_status': 'high',
              'tier': 'HIGH',
              'method': 'search_logs',
              'mode': 'fallback',
              'confidence': 'medium',
              'samples': 14,
              'quality_score': 4.6,
              'capacity': 3,
              'status': 'occupied',
              'has_wifi': true,
              'has_ac': true,
              'has_bathroom': true,
              'has_kitchen': true,
              'has_parking': true,
            },
          ],
        },
      ],
      'cities_analysis': <String, dynamic>{
        'Tandag City': <String, dynamic>{
          'city': 'Tandag City',
          'total_searches': 185,
          'avg_budget': 3200,
          'min_budget': 1500,
          'max_budget': 6000,
          'avg_room_price': 3100,
          'total_rooms': 24,
          'available_rooms': 14,
          'amenity_demand': <Map<String, dynamic>>[
            <String, dynamic>{
              'key': 'wifi',
              'name': 'WiFi',
              'count': 160,
              'percentage': 86.5,
            },
            <String, dynamic>{
              'key': 'ac',
              'name': 'Aircon',
              'count': 92,
              'percentage': 49.7,
            },
          ],
          'budget_ranges': <Map<String, dynamic>>[
            <String, dynamic>{
              'label': '₱1.5k – ₱3k',
              'count': 110,
              'percentage': 59.5,
            },
            <String, dynamic>{
              'label': '₱3k – ₱5k',
              'count': 75,
              'percentage': 40.5,
            },
          ],
        },
      },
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
  }
}

class _FakeAdminRepo extends AdminRepository {
  _FakeAdminRepo() : super(ApiClient(Dio()));

  @override
  Future<BoardingHouseModel> getBoardingHouse(int id) async {
    return BoardingHouseModel(
      id: id,
      ownerId: 2,
      ownerName: 'Maria Clara Santos-Dela Cruz',
      name: 'Bayview Architectural Boarding Residences & Annex',
      address:
          'Purok 7-B, National Highway Corner Bonifacio Extension, Barangay Bag-ong Lungsod',
      city: 'Tandag City',
      contactNumber: '09171234567',
      latitude: 9.0783,
      longitude: 126.1986,
    );
  }

  @override
  Future<AiAdminStatusResponse> getAiStatus() async {
    return AiAdminStatusResponse.fromJson(<String, dynamic>{
      'total_training_samples': 64,
      'trained_cities_count': 1,
      'cities': <Map<String, dynamic>>[
        <String, dynamic>{
          'city': 'San Miguel',
          'training_samples': 8,
          'total_rooms': 6,
          'is_trained': false,
          'tier_counts': <String, int>{'LOW': 2, 'MID': 3, 'HIGH': 1},
          'tier_sample_counts': <String, int>{'LOW': 3, 'MID': 3, 'HIGH': 2},
          'legacy_model': <String, dynamic>{
            'is_trained': false,
            'training_samples': 0,
          },
          'tiered_models': <String, dynamic>{},
        },
        <String, dynamic>{
          'city': 'Tandag City',
          'training_samples': 56,
          'total_rooms': 24,
          'is_trained': true,
          'last_trained': '2026-12-15T10:30:00Z',
          'tier_counts': <String, int>{'LOW': 8, 'MID': 10, 'HIGH': 6},
          'tier_sample_counts': <String, int>{'LOW': 18, 'MID': 22, 'HIGH': 16},
          'legacy_model': <String, dynamic>{
            'is_trained': true,
            'training_samples': 56,
            'final_error': 142.35,
            'w_budget': 0.62,
            'w_wifi': 280.0,
            'w_ac': 650.0,
            'w_bathroom': 320.0,
            'w_kitchen': 210.0,
            'w_parking': 150.0,
            'bias': 1100.0,
            'last_trained': '2026-12-15T10:30:00Z',
            'model_version': 'v2.1',
          },
          'tiered_models': <String, dynamic>{
            'LOW': <String, dynamic>{
              'tier': 'LOW',
              'is_trained': true,
              'training_samples': 18,
              'final_error': 98.4,
              'w_budget': 0.55,
              'w_wifi': 180.0,
              'w_ac': 400.0,
              'w_bathroom': 220.0,
              'w_kitchen': 120.0,
              'w_parking': 90.0,
              'bias': 950.0,
              'last_trained': '2026-12-15T10:30:00Z',
              'model_version': 'v2.1-low',
            },
            'MID': <String, dynamic>{
              'tier': 'MID',
              'is_trained': true,
              'training_samples': 22,
              'final_error': 115.2,
              'w_budget': 0.64,
              'w_wifi': 250.0,
              'w_ac': 620.0,
              'w_bathroom': 310.0,
              'w_kitchen': 190.0,
              'w_parking': 140.0,
              'bias': 1250.0,
              'last_trained': '2026-12-15T10:30:00Z',
              'model_version': 'v2.1-mid',
            },
            'HIGH': <String, dynamic>{
              'tier': 'HIGH',
              'is_trained': true,
              'training_samples': 16,
              'final_error': 164.8,
              'w_budget': 0.72,
              'w_wifi': 320.0,
              'w_ac': 880.0,
              'w_bathroom': 440.0,
              'w_kitchen': 290.0,
              'w_parking': 210.0,
              'bias': 1680.0,
              'last_trained': '2026-12-15T10:30:00Z',
              'model_version': 'v2.1-high',
            },
          },
        },
      ],
      'training_logs': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 1,
          'city': 'Tandag City',
          'tier': 'MID',
          'model_type': 'TIERED',
          'samples_used': 22,
          'final_error': 115.20,
          'iterations': 500,
          'trained_at': '2026-12-15T10:30:00Z',
        },
        <String, dynamic>{
          'id': 2,
          'city': 'Tandag City',
          'tier': null,
          'model_type': 'LEGACY',
          'samples_used': 56,
          'final_error': 142.35,
          'iterations': 500,
          'trained_at': '2026-12-15T10:29:45Z',
        },
      ],
    });
  }
}

/// Pumps [home] at [viewport] inside a themed [ProviderScope] and fails if
/// ANY [FlutterError] (including RenderFlex overflows) is emitted.
Future<void> _pumpAndAssertZeroErrors(
  WidgetTester tester, {
  required Size viewport,
  required Widget home,
  List<dynamic> overrides = const <dynamic>[],
  bool settle = true,
}) async {
  tester.view.physicalSize = viewport;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  final capturedErrors = <FlutterErrorDetails>[];
  final previousOnError = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails details) {
    capturedErrors.add(details);
  };

  try {
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides.cast(),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: home,
        ),
      ),
    );

    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }
  } finally {
    FlutterError.onError = previousOnError;
  }

  final dynamic exception = tester.takeException();
  expect(
    exception,
    isNull,
    reason: 'Unexpected widget exception at ${viewport.width.toInt()}x${viewport.height.toInt()}: $exception',
  );
  expect(
    capturedErrors,
    isEmpty,
    reason:
        'FlutterError(s) detected at ${viewport.width.toInt()}x${viewport.height.toInt()}:\n'
        '${capturedErrors.map((e) => e.exceptionAsString()).join('\n---\n')}',
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('H2: BrandNavbar authenticated as Admin (Long Name)', () {
    for (final viewport in const <Size>[_tabletSize, _desktopSize]) {
      testWidgets(
        'renders cleanly without overflow at ${viewport.width.toInt()}x${viewport.height.toInt()}',
        (WidgetTester tester) async {
          await _pumpAndAssertZeroErrors(
            tester,
            viewport: viewport,
            overrides: [
              authProvider.overrideWith(
                () => _StubAuthNotifier(
                  const AuthState.authenticated(
                    user: _longNameAdmin,
                    token: 'admin-tok',
                  ),
                ),
              ),
            ],
            home: Scaffold(
              appBar: BrandNavbar(
                currentPath: '/',
                onNavigate: (_) {},
              ),
              body: const SizedBox.shrink(),
            ),
          );

          expect(find.text('BH FINDER'), findsOneWidget);
          if (viewport == _desktopSize) {
            expect(find.text('Administrator Long Name'), findsOneWidget);
            expect(find.text('ADMIN'), findsOneWidget);
            expect(find.text('Logout'), findsOneWidget);
          } else {
            expect(find.byTooltip('Navigation menu'), findsOneWidget);
          }
        },
      );
    }
  });

  group('HomeScreen responsive layout', () {
    for (final viewport in const <Size>[_mobileSize, _desktopSize]) {
      testWidgets(
        'renders cleanly without overflow at ${viewport.width.toInt()}x${viewport.height.toInt()}',
        (WidgetTester tester) async {
          await _pumpAndAssertZeroErrors(
            tester,
            viewport: viewport,
            overrides: [
              publicRepositoryProvider.overrideWithValue(_FakePublicRepo()),
              authProvider.overrideWith(
                () => _StubAuthNotifier(const AuthState.unauthenticated()),
              ),
            ],
            home: const HomeScreen(),
          );

          expect(find.text('Find Your Perfect Boarding House'), findsOneWidget);
          expect(find.text('Find My Room'), findsOneWidget);
        },
      );
    }
  });

  group('Auth screens (LoginScreen & RegisterScreen) across viewports', () {
    for (final viewport in const <Size>[
      _mobileSize,
      _tabletSize,
      _desktopSize,
    ]) {
      testWidgets(
        'LoginScreen renders cleanly at ${viewport.width.toInt()}x${viewport.height.toInt()}',
        (WidgetTester tester) async {
          await _pumpAndAssertZeroErrors(
            tester,
            viewport: viewport,
            overrides: [
              authProvider.overrideWith(
                () => _StubAuthNotifier(const AuthState.unauthenticated()),
              ),
            ],
            home: const LoginScreen(),
          );

          expect(find.text('Welcome Back'), findsOneWidget);
          expect(find.text('Sign In'), findsOneWidget);
        },
      );

      testWidgets(
        'RegisterScreen renders cleanly at ${viewport.width.toInt()}x${viewport.height.toInt()}',
        (WidgetTester tester) async {
          await _pumpAndAssertZeroErrors(
            tester,
            viewport: viewport,
            overrides: [
              authProvider.overrideWith(
                () => _StubAuthNotifier(const AuthState.unauthenticated()),
              ),
            ],
            home: const RegisterScreen(),
          );

          expect(find.text('Register as Owner'), findsOneWidget);
          expect(find.text('Create Owner Account'), findsOneWidget);
        },
      );
    }
  });

  group('H3 & H4: Owner mobile responsive layouts (375x812)', () {
    testWidgets(
      'OwnerDashboardScreen with recent boarding houses renders without overflow at 375x812',
      (WidgetTester tester) async {
        await _pumpAndAssertZeroErrors(
          tester,
          viewport: _mobileSize,
          overrides: [
            authProvider.overrideWith(
              () => _StubAuthNotifier(
                const AuthState.authenticated(
                  user: _ownerUser,
                  token: 'owner-tok',
                ),
              ),
            ),
            ownerRepositoryProvider.overrideWithValue(_FakeOwnerRepo()),
          ],
          home: const OwnerShell(
            currentPath: '/owner/dashboard',
            child: OwnerDashboardScreen(),
          ),
        );

        expect(
          find.text('Bayview Residences & Student Suites Wing A'),
          findsOneWidget,
        );
        expect(find.text('Pacific Breeze Dormitory'), findsOneWidget);
      },
    );

    testWidgets(
      'OwnerPricingInsightsScreen with long address renders without overflow at 375x812',
      (WidgetTester tester) async {
        await _pumpAndAssertZeroErrors(
          tester,
          viewport: _mobileSize,
          overrides: [
            authProvider.overrideWith(
              () => _StubAuthNotifier(
                const AuthState.authenticated(
                  user: _ownerUser,
                  token: 'owner-tok',
                ),
              ),
            ),
            ownerRepositoryProvider.overrideWithValue(_FakeOwnerRepo()),
          ],
          home: const OwnerShell(
            currentPath: '/owner/pricing-insights',
            child: OwnerPricingInsightsScreen(),
          ),
        );

        expect(
          find.text('Bayview Architectural Boarding Residences & Annex'),
          findsOneWidget,
        );
        expect(find.textContaining('Room #101-A'), findsOneWidget);
      },
    );
  });

  group('H5 & H6: Admin mobile responsive layouts (375x812)', () {
    testWidgets(
      'AdminAiModelsScreen with untrained city card & training log renders without overflow at 375x812',
      (WidgetTester tester) async {
        await _pumpAndAssertZeroErrors(
          tester,
          viewport: _mobileSize,
          overrides: [
            authProvider.overrideWith(
              () => _StubAuthNotifier(
                const AuthState.authenticated(
                  user: _longNameAdmin,
                  token: 'admin-tok',
                ),
              ),
            ),
            adminRepositoryProvider.overrideWithValue(_FakeAdminRepo()),
          ],
          home: const AdminShell(
            currentPath: '/admin/ai-models',
            child: AdminAiModelsScreen(),
          ),
        );

        expect(find.text('San Miguel'), findsWidgets);
        expect(find.text('Tandag City'), findsWidgets);
        expect(find.text('Train All Cities'), findsOneWidget);
      },
    );

    testWidgets(
      'AdminRoomFormScreen renders without overflow at 375x812',
      (WidgetTester tester) async {
        await _pumpAndAssertZeroErrors(
          tester,
          viewport: _mobileSize,
          overrides: [
            authProvider.overrideWith(
              () => _StubAuthNotifier(
                const AuthState.authenticated(
                  user: _longNameAdmin,
                  token: 'admin-tok',
                ),
              ),
            ),
            adminRepositoryProvider.overrideWithValue(_FakeAdminRepo()),
          ],
          home: const AdminShell(
            currentPath: '/admin/boarding-houses/5/rooms/new',
            child: AdminRoomFormScreen(boardingHouseId: 5),
          ),
        );

        expect(find.text('Room Number *'), findsOneWidget);
        expect(find.text('Create Room'), findsOneWidget);
      },
    );
  });

  group('H8: AuthHydrationScreen & NotFoundScreen across mobile & desktop', () {
    for (final viewport in const <Size>[_mobileSize, _desktopSize]) {
      testWidgets(
        'AuthHydrationScreen renders cleanly at ${viewport.width.toInt()}x${viewport.height.toInt()}',
        (WidgetTester tester) async {
          await _pumpAndAssertZeroErrors(
            tester,
            viewport: viewport,
            settle: false,
            home: const AuthHydrationScreen(),
          );

          expect(find.text('BH FINDER'), findsOneWidget);
          expect(find.text('Restoring your session...'), findsOneWidget);
        },
      );

      testWidgets(
        'NotFoundScreen renders cleanly at ${viewport.width.toInt()}x${viewport.height.toInt()}',
        (WidgetTester tester) async {
          await _pumpAndAssertZeroErrors(
            tester,
            viewport: viewport,
            overrides: [
              authProvider.overrideWith(
                () => _StubAuthNotifier(const AuthState.unauthenticated()),
              ),
            ],
            home: const NotFoundScreen(
              requestedPath:
                  '/owner/boarding-houses/invalid-slug-that-does-not-exist/rooms/999',
            ),
          );

          expect(find.text('ERROR 404'), findsOneWidget);
          expect(find.text('Page Not Found'), findsOneWidget);
        },
      );
    }
  });
}
