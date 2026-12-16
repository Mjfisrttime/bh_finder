import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bh_finder_web/core/auth/auth_provider.dart';
import 'package:bh_finder_web/core/config/app_config.dart';
import 'package:bh_finder_web/core/models/models.dart';
import 'package:bh_finder_web/core/network/api_client.dart';
import 'package:bh_finder_web/core/network/api_exception.dart';
import 'package:bh_finder_web/core/router/app_router.dart';
import 'package:bh_finder_web/core/theme/app_theme.dart';
import 'package:bh_finder_web/core/widgets/brand_navbar.dart';
import 'package:bh_finder_web/core/widgets/portal_shell.dart';
import 'package:bh_finder_web/features/admin/admin_repository.dart';
import 'package:bh_finder_web/features/admin/admin_shell.dart';
import 'package:bh_finder_web/features/owner/owner_repository.dart';
import 'package:bh_finder_web/features/owner/owner_shell.dart';
import 'package:bh_finder_web/features/profile/account_profile_screen.dart';
import 'package:bh_finder_web/main.dart';

const Size _mobileSize = Size(375, 812);
const Size _tabletSize = Size(820, 1180);
const Size _desktopSize = Size(1440, 900);

const UserModel _ownerUser = UserModel(
  id: 12,
  email: 'maria.santos@bhfinder.test',
  fullName: 'Maria Santos',
  phone: '09171234567',
  role: 'owner',
  createdAt: '2026-01-15T08:00:00Z',
);

const UserModel _adminUser = UserModel(
  id: 1,
  email: 'admin.supervisor@bhfinder.test',
  fullName: 'System Administrator',
  phone: null,
  role: 'admin',
  createdAt: '2025-11-01T00:00:00Z',
);

const UserModel _longNameOwner = UserModel(
  id: 42,
  email: 'maria.clara.santos.delacruz.very.long.email@bhfinder-residences.test',
  fullName: 'Maria Clara Evangelista Santos-Dela Cruz',
  phone: '+63 917 888 9999',
  role: 'owner',
  createdAt: '2026-02-20T10:30:00Z',
);

class _FakeAuthNotifier extends AuthNotifier {
  _FakeAuthNotifier(
    this._initialState, {
    this.profileError,
    this.passwordError,
  });

  final AuthState _initialState;
  ApiException? profileError;
  ApiException? passwordError;

  final List<Map<String, dynamic>> profileCalls = <Map<String, dynamic>>[];
  final List<Map<String, dynamic>> passwordCalls = <Map<String, dynamic>>[];

  @override
  AuthState build() => _initialState;

  @override
  Future<void> hydrate() async {}

  @override
  Future<UserModel> updateProfile({
    required String fullName,
    required String email,
    String? phone,
  }) async {
    profileCalls.add(<String, dynamic>{
      'full_name': fullName,
      'email': email,
      'phone': phone,
    });

    if (profileError != null) {
      throw profileError!;
    }

    final current = state.user!;
    final trimmedPhone = phone?.trim();
    final updated = UserModel(
      id: current.id,
      email: email.trim(),
      fullName: fullName.trim(),
      phone: (trimmedPhone == null || trimmedPhone.isEmpty)
          ? null
          : trimmedPhone,
      role: current.role,
      createdAt: current.createdAt,
    );
    state = AuthState.authenticated(
      user: updated,
      token: state.token ?? 'test-token',
    );
    return updated;
  }

  @override
  Future<void> updatePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) async {
    passwordCalls.add(<String, dynamic>{
      'current_password': currentPassword,
      'password': password,
      'password_confirmation': passwordConfirmation,
    });

    if (passwordError != null) {
      throw passwordError!;
    }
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
}

Future<void> _pumpAndAssertZeroErrors(
  WidgetTester tester, {
  required Size viewport,
  required Widget home,
  List<dynamic> overrides = const <dynamic>[],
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
    await tester.pumpAndSettle();
  } finally {
    FlutterError.onError = previousOnError;
  }

  final dynamic exception = tester.takeException();
  expect(
    exception,
    isNull,
    reason:
        'Unexpected widget exception at ${viewport.width.toInt()}x${viewport.height.toInt()}: $exception',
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

  group('AuthNotifier updateProfile & updatePassword', () {
    test(
      'updateProfile calls PUT /auth/profile, updates AuthState live, and persists user',
      () async {
        RequestOptions? capturedRequest;
        final dio = Dio(BaseOptions(baseUrl: 'http://localhost/api'));
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              capturedRequest = options;
              if (options.path == '/auth/me') {
                handler.resolve(
                  Response<dynamic>(
                    requestOptions: options,
                    statusCode: 200,
                    data: <String, dynamic>{
                      'success': true,
                      'data': <String, dynamic>{'user': _ownerUser.toJson()},
                    },
                  ),
                );
                return;
              }
              handler.resolve(
                Response<dynamic>(
                  requestOptions: options,
                  statusCode: 200,
                  data: <String, dynamic>{
                    'success': true,
                    'message': 'Profile updated.',
                    'data': <String, dynamic>{
                      'user': <String, dynamic>{
                        'id': 12,
                        'full_name': 'Maria Elena Santos',
                        'email': 'maria.elena@bhfinder.test',
                        'phone': null,
                        'role': 'owner',
                        'created_at': '2026-01-15T08:00:00Z',
                      },
                    },
                  },
                ),
              );
            },
          ),
        );

        SharedPreferences.setMockInitialValues(<String, Object>{
          AppConfig.authTokenKey: 'sanctum-token-123',
          AppConfig.authUserKey: jsonEncode(_ownerUser.toJson()),
        });

        final container = ProviderContainer(
          overrides: [
            dioProvider.overrideWithValue(dio),
          ],
        );
        addTearDown(container.dispose);

        await container.read(authProvider.notifier).hydrate();
        expect(container.read(authProvider).isAuthenticated, isTrue);

        final updated = await container
            .read(authProvider.notifier)
            .updateProfile(
              fullName: '  Maria Elena Santos  ',
              email: '  maria.elena@bhfinder.test  ',
              phone: '   ',
            );

        expect(capturedRequest?.method, 'PUT');
        expect(capturedRequest?.path, '/auth/profile');
        expect(capturedRequest?.data, <String, dynamic>{
          'full_name': 'Maria Elena Santos',
          'email': 'maria.elena@bhfinder.test',
          'phone': null,
        });

        expect(updated.fullName, 'Maria Elena Santos');
        expect(updated.email, 'maria.elena@bhfinder.test');
        expect(updated.phone, isNull);

        final nextAuth = container.read(authProvider);
        expect(nextAuth.isAuthenticated, isTrue);
        expect(nextAuth.token, 'sanctum-token-123');
        expect(nextAuth.user?.fullName, 'Maria Elena Santos');
        expect(nextAuth.user?.email, 'maria.elena@bhfinder.test');

        final prefs = await SharedPreferences.getInstance();
        final persistedJson = prefs.getString(AppConfig.authUserKey);
        expect(persistedJson, isNotNull);
        final persistedMap = jsonDecode(persistedJson!) as Map<String, dynamic>;
        expect(persistedMap['full_name'], 'Maria Elena Santos');
        expect(persistedMap['email'], 'maria.elena@bhfinder.test');
      },
    );

    test(
      'updateProfile & updatePassword rethrow 422 ApiException without clearing authenticated state',
      () async {
        final dio = Dio(BaseOptions(baseUrl: 'http://localhost/api'));
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              if (options.path == '/auth/me') {
                handler.resolve(
                  Response<dynamic>(
                    requestOptions: options,
                    statusCode: 200,
                    data: <String, dynamic>{
                      'success': true,
                      'data': <String, dynamic>{'user': _ownerUser.toJson()},
                    },
                  ),
                );
                return;
              }

              if (options.path == '/auth/profile') {
                handler.reject(
                  DioException(
                    requestOptions: options,
                    type: DioExceptionType.badResponse,
                    response: Response<dynamic>(
                      requestOptions: options,
                      statusCode: 422,
                      data: <String, dynamic>{
                        'success': false,
                        'message': 'Validation failed.',
                        'errors': <String, dynamic>{
                          'email': <String>['The email has already been taken.'],
                        },
                      },
                    ),
                  ),
                );
                return;
              }

              if (options.path == '/auth/password') {
                handler.reject(
                  DioException(
                    requestOptions: options,
                    type: DioExceptionType.badResponse,
                    response: Response<dynamic>(
                      requestOptions: options,
                      statusCode: 422,
                      data: <String, dynamic>{
                        'success': false,
                        'message': 'Validation failed.',
                        'errors': <String, dynamic>{
                          'current_password': <String>[
                            'Current password is incorrect.',
                          ],
                        },
                      },
                    ),
                  ),
                );
                return;
              }
            },
          ),
        );

        SharedPreferences.setMockInitialValues(<String, Object>{
          AppConfig.authTokenKey: 'sanctum-token-456',
          AppConfig.authUserKey: jsonEncode(_ownerUser.toJson()),
        });

        final container = ProviderContainer(
          overrides: [
            dioProvider.overrideWithValue(dio),
          ],
        );
        addTearDown(container.dispose);

        await container.read(authProvider.notifier).hydrate();

        await expectLater(
          container.read(authProvider.notifier).updateProfile(
                fullName: 'Maria Santos',
                email: 'taken@bhfinder.test',
              ),
          throwsA(
            isA<ApiException>()
                .having((e) => e.statusCode, 'statusCode', 422)
                .having(
                  (e) => e.firstErrorFor('email'),
                  'email error',
                  'The email has already been taken.',
                ),
          ),
        );

        expect(container.read(authProvider).isAuthenticated, isTrue);
        expect(container.read(authProvider).user?.email, _ownerUser.email);

        await expectLater(
          container.read(authProvider.notifier).updatePassword(
                currentPassword: 'wrong-password',
                password: 'newpassword123',
                passwordConfirmation: 'newpassword123',
              ),
          throwsA(
            isA<ApiException>()
                .having((e) => e.statusCode, 'statusCode', 422)
                .having(
                  (e) => e.firstErrorFor('current_password'),
                  'current_password error',
                  'Current password is incorrect.',
                ),
          ),
        );

        expect(container.read(authProvider).isAuthenticated, isTrue);
        expect(container.read(authProvider).token, 'sanctum-token-456');
      },
    );
  });

  group('AccountProfileScreen — Profile & Password Forms', () {
    testWidgets(
      'renders user details, validates profile inputs, submits updateProfile, and updates UI live',
      (WidgetTester tester) async {
        tester.view.physicalSize = _desktopSize;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final fakeAuth = _FakeAuthNotifier(
          const AuthState.authenticated(user: _ownerUser, token: 'tok-owner'),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(() => fakeAuth),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const OwnerShell(
                currentPath: '/owner/profile',
                child: AccountProfileScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Identity card renders user details & tabular ID
        expect(find.text('Maria Santos'), findsWidgets);
        expect(find.text('maria.santos@bhfinder.test'), findsWidgets);
        expect(find.text('09171234567'), findsWidgets);
        expect(find.text('BOARDING HOUSE OWNER'), findsOneWidget);
        expect(find.text('ID #12'), findsOneWidget);
        expect(find.text('Personal Information'), findsOneWidget);
        expect(find.text('Change Password'), findsOneWidget);

        final nameField = find.byKey(
          const ValueKey<String>('profile_full_name_field'),
        );
        final emailField = find.byKey(
          const ValueKey<String>('profile_email_field'),
        );
        final phoneField = find.byKey(
          const ValueKey<String>('profile_phone_field'),
        );

        // Invalid values trigger inline validation errors
        await tester.enterText(nameField, '');
        await tester.enterText(emailField, 'not-an-email');
        await tester.enterText(phoneField, 'abc');
        await tester.pumpAndSettle();

        await tester.tap(find.text('Save Changes'));
        await tester.pumpAndSettle();

        expect(find.text('Full name is required.'), findsOneWidget);
        expect(find.text('Please enter a valid email address.'), findsOneWidget);
        expect(
          find.text('Enter a valid phone number (7–20 characters).'),
          findsOneWidget,
        );
        expect(fakeAuth.profileCalls, isEmpty);

        // Reset restores saved values cleanly
        await tester.tap(find.text('Reset'));
        await tester.pumpAndSettle();
        expect(find.text('Full name is required.'), findsNothing);
        expect(find.text('Please enter a valid email address.'), findsNothing);

        // Valid edit submits updateProfile and reflects updated name & email live
        await tester.enterText(nameField, 'Maria Clara Reyes');
        await tester.enterText(emailField, 'maria.reyes@bhfinder.test');
        await tester.enterText(phoneField, '+63 918 555 0199');
        await tester.pumpAndSettle();

        await tester.tap(find.text('Save Changes'));
        await tester.pumpAndSettle();

        expect(fakeAuth.profileCalls.length, 1);
        expect(fakeAuth.profileCalls.first, <String, dynamic>{
          'full_name': 'Maria Clara Reyes',
          'email': 'maria.reyes@bhfinder.test',
          'phone': '+63 918 555 0199',
        });

        expect(find.text('Your profile details have been saved.'), findsOneWidget);
        expect(find.text('Profile updated successfully.'), findsOneWidget);
        // Updated name/email reflected live in identity header & sidebar
        expect(find.text('Maria Clara Reyes'), findsWidgets);
        expect(find.text('maria.reyes@bhfinder.test'), findsWidgets);
        expect(find.text('MR'), findsWidgets);
      },
    );

    testWidgets(
      'displays 422 server email error on profile save and clears immediately on edit',
      (WidgetTester tester) async {
        tester.view.physicalSize = _desktopSize;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final fakeAuth = _FakeAuthNotifier(
          const AuthState.authenticated(user: _ownerUser, token: 'tok-owner'),
          profileError: const ApiException(
            statusCode: 422,
            message: 'Validation failed.',
            fieldErrors: <String, List<String>>{
              'email': <String>['The email address is already in use.'],
            },
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(() => fakeAuth),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const OwnerShell(
                currentPath: '/owner/profile',
                child: AccountProfileScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final emailField = find.byKey(
          const ValueKey<String>('profile_email_field'),
        );
        await tester.enterText(emailField, 'duplicate@bhfinder.test');
        await tester.pumpAndSettle();

        await tester.tap(find.text('Save Changes'));
        await tester.pumpAndSettle();

        expect(
          find.text('The email address is already in use.'),
          findsOneWidget,
        );
        expect(find.text('Validation failed.'), findsOneWidget);

        // Editing email clears the 422 inline field error immediately
        await tester.enterText(emailField, 'unique.owner@bhfinder.test');
        await tester.pumpAndSettle();

        final emailDecorator = tester.widget<InputDecorator>(
          find.descendant(
            of: emailField,
            matching: find.byType(InputDecorator),
          ),
        );
        expect(emailDecorator.decoration.errorText, isNull);
        expect(find.text('The email address is already in use.'), findsNothing);
      },
    );

    testWidgets(
      'validates password rules, shows & clears 422 current_password error on edit, and clears fields on success',
      (WidgetTester tester) async {
        tester.view.physicalSize = _desktopSize;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final fakeAuth = _FakeAuthNotifier(
          const AuthState.authenticated(user: _adminUser, token: 'tok-admin'),
          passwordError: const ApiException(
            statusCode: 422,
            message: 'Current password verification failed.',
            fieldErrors: <String, List<String>>{
              'current_password': <String>['The current password is incorrect.'],
            },
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(() => fakeAuth),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const AdminShell(
                currentPath: '/admin/profile',
                child: AccountProfileScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('ADMINISTRATOR'), findsOneWidget);
        expect(find.text('Not provided'), findsOneWidget);

        final currentField = find.byKey(
          const ValueKey<String>('profile_current_password_field'),
        );
        final newField = find.byKey(
          const ValueKey<String>('profile_new_password_field'),
        );
        final confirmField = find.byKey(
          const ValueKey<String>('profile_confirm_password_field'),
        );

        // Test short new password & mismatch confirmation
        await tester.enterText(currentField, 'oldpass123');
        await tester.enterText(newField, '123');
        await tester.enterText(confirmField, '456');
        await tester.tap(find.text('Update Password'));
        await tester.pumpAndSettle();

        expect(
          find.text('New password must be at least 6 characters.'),
          findsOneWidget,
        );
        expect(find.text('Passwords do not match.'), findsOneWidget);
        expect(fakeAuth.passwordCalls, isEmpty);

        // Test new password identical to current password
        await tester.enterText(newField, 'oldpass123');
        await tester.enterText(confirmField, 'oldpass123');
        await tester.tap(find.text('Update Password'));
        await tester.pumpAndSettle();

        expect(
          find.text('New password must differ from your current password.'),
          findsOneWidget,
        );
        expect(fakeAuth.passwordCalls, isEmpty);

        // Valid inputs trigger API -> server returns 422 current_password error
        await tester.enterText(newField, 'NewSecurePass1!');
        await tester.enterText(confirmField, 'NewSecurePass1!');
        await tester.tap(find.text('Update Password'));
        await tester.pumpAndSettle();

        expect(fakeAuth.passwordCalls.length, 1);
        expect(
          find.text('The current password is incorrect.'),
          findsOneWidget,
        );
        expect(
          find.text('Current password verification failed.'),
          findsOneWidget,
        );

        // Editing Current Password clears the 422 inline field error immediately
        await tester.enterText(currentField, 'correctCurrentPass');
        await tester.pumpAndSettle();

        final currentDecorator = tester.widget<InputDecorator>(
          find.descendant(
            of: currentField,
            matching: find.byType(InputDecorator),
          ),
        );
        expect(currentDecorator.decoration.errorText, isNull);
        expect(find.text('The current password is incorrect.'), findsNothing);

        // Now succeed -> clears all 3 password controllers & displays success banner
        fakeAuth.passwordError = null;
        await tester.tap(find.text('Update Password'));
        await tester.pumpAndSettle();

        expect(fakeAuth.passwordCalls.length, 2);
        expect(
          find.text(
            'Password updated successfully. Other active sessions have been signed out.',
          ),
          findsOneWidget,
        );
        expect(
          find.textContaining('Password updated successfully.'),
          findsWidgets,
        );

        final currentEditable = tester.widget<TextField>(
          find.descendant(of: currentField, matching: find.byType(TextField)),
        );
        final newEditable = tester.widget<TextField>(
          find.descendant(of: newField, matching: find.byType(TextField)),
        );
        final confirmEditable = tester.widget<TextField>(
          find.descendant(of: confirmField, matching: find.byType(TextField)),
        );
        expect(currentEditable.controller?.text, isEmpty);
        expect(newEditable.controller?.text, isEmpty);
        expect(confirmEditable.controller?.text, isEmpty);
      },
    );
  });

  group('Responsive Layout & Navigation Discovery', () {
    for (final viewport in const <Size>[
      _mobileSize,
      _tabletSize,
      _desktopSize,
    ]) {
      testWidgets(
        'OwnerShell + AccountProfileScreen renders with zero overflow at ${viewport.width.toInt()}x${viewport.height.toInt()}',
        (WidgetTester tester) async {
          await _pumpAndAssertZeroErrors(
            tester,
            viewport: viewport,
            overrides: [
              authProvider.overrideWith(
                () => _FakeAuthNotifier(
                  const AuthState.authenticated(
                    user: _longNameOwner,
                    token: 'tok-owner',
                  ),
                ),
              ),
            ],
            home: const OwnerShell(
              currentPath: '/owner/profile',
              child: AccountProfileScreen(),
            ),
          );

          expect(find.text('Account Profile'), findsOneWidget);
          expect(find.text('Personal Information'), findsOneWidget);
          expect(find.text('Change Password'), findsOneWidget);
        },
      );

      testWidgets(
        'AdminShell + AccountProfileScreen renders with zero overflow at ${viewport.width.toInt()}x${viewport.height.toInt()}',
        (WidgetTester tester) async {
          await _pumpAndAssertZeroErrors(
            tester,
            viewport: viewport,
            overrides: [
              authProvider.overrideWith(
                () => _FakeAuthNotifier(
                  const AuthState.authenticated(
                    user: _adminUser,
                    token: 'tok-admin',
                  ),
                ),
              ),
            ],
            home: const AdminShell(
              currentPath: '/admin/profile',
              child: AccountProfileScreen(),
            ),
          );

          expect(find.text('Account Profile'), findsOneWidget);
          expect(find.text('ADMINISTRATOR'), findsOneWidget);
          expect(find.text('Personal Information'), findsOneWidget);
          expect(find.text('Change Password'), findsOneWidget);
        },
      );
    }

    testWidgets(
      'PortalShell bottom user card navigates to profile and closes mobile drawer',
      (WidgetTester tester) async {
        tester.view.physicalSize = _mobileSize;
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
                () => _FakeAuthNotifier(
                  const AuthState.authenticated(
                    user: _ownerUser,
                    token: 'tok-owner',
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
                navItems: OwnerShell.ownerNavItems,
                onNavigate: navigatedRoutes.add,
                child: const Center(child: Text('Body')),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final scaffoldState = tester.state<ScaffoldState>(
          find.byType(Scaffold),
        );
        await tester.tap(find.byTooltip('Open navigation menu'));
        await tester.pumpAndSettle();
        expect(scaffoldState.isDrawerOpen, isTrue);

        // Tap the sidebar bottom account card
        await tester.tap(find.byTooltip('Edit Profile'));
        await tester.pumpAndSettle();

        expect(navigatedRoutes, <String>['/owner/profile']);
        expect(scaffoldState.isDrawerOpen, isFalse);
      },
    );

    testWidgets(
      'BrandNavbar desktop user pill navigates to /admin/profile without overflow',
      (WidgetTester tester) async {
        final desktopRoutes = <String>[];
        await _pumpAndAssertZeroErrors(
          tester,
          viewport: _desktopSize,
          overrides: [
            authProvider.overrideWith(
              () => _FakeAuthNotifier(
                const AuthState.authenticated(
                  user: _adminUser,
                  token: 'tok-admin',
                ),
              ),
            ),
          ],
          home: Scaffold(
            appBar: BrandNavbar(
              currentPath: '/',
              onNavigate: desktopRoutes.add,
            ),
            body: const SizedBox.shrink(),
          ),
        );

        await tester.tap(find.byTooltip('Edit Account Profile'));
        await tester.pumpAndSettle();
        expect(desktopRoutes, <String>['/admin/profile']);
      },
    );

    testWidgets(
      'BrandNavbar tablet compact menu My Profile item navigates to /owner/profile without overflow',
      (WidgetTester tester) async {
        final tabletRoutes = <String>[];
        await _pumpAndAssertZeroErrors(
          tester,
          viewport: _tabletSize,
          overrides: [
            authProvider.overrideWith(
              () => _FakeAuthNotifier(
                const AuthState.authenticated(
                  user: _ownerUser,
                  token: 'tok-owner',
                ),
              ),
            ),
          ],
          home: Scaffold(
            appBar: BrandNavbar(
              currentPath: '/',
              onNavigate: tabletRoutes.add,
            ),
            body: const SizedBox.shrink(),
          ),
        );

        await tester.tap(find.byTooltip('Navigation menu'));
        await tester.pumpAndSettle();
        expect(find.text('My Profile'), findsOneWidget);

        await tester.tap(find.text('My Profile'));
        await tester.pumpAndSettle();
        expect(tabletRoutes, <String>['/owner/profile']);
      },
    );
  });

  group('Router Guards for /owner/profile & /admin/profile', () {
    test('resolveAppRedirect protects profile routes by authentication and role', () {
      const guest = AuthState.unauthenticated();
      const owner = AuthState.authenticated(user: _ownerUser, token: 'tok-o');
      const admin = AuthState.authenticated(user: _adminUser, token: 'tok-a');

      expect(
        resolveAppRedirect(auth: guest, uri: Uri.parse('/owner/profile')),
        '/login?from=%2Fowner%2Fprofile',
      );
      expect(
        resolveAppRedirect(auth: guest, uri: Uri.parse('/admin/profile')),
        '/login?from=%2Fadmin%2Fprofile',
      );
      expect(
        resolveAppRedirect(auth: owner, uri: Uri.parse('/admin/profile')),
        '/owner/dashboard',
      );
      expect(
        resolveAppRedirect(auth: admin, uri: Uri.parse('/owner/profile')),
        '/admin/dashboard',
      );
      expect(
        resolveAppRedirect(auth: owner, uri: Uri.parse('/owner/profile')),
        isNull,
      );
      expect(
        resolveAppRedirect(auth: admin, uri: Uri.parse('/admin/profile')),
        isNull,
      );
    });

    testWidgets(
      'unauthenticated /owner/profile redirects to /login?from=%2Fowner%2Fprofile',
      (WidgetTester tester) async {
        tester.view.physicalSize = _desktopSize;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final container = ProviderContainer(
          overrides: [
            authProvider.overrideWith(
              () => _FakeAuthNotifier(const AuthState.unauthenticated()),
            ),
            routerInitialLocationProvider.overrideWithValue('/owner/profile'),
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

        final uri = container
            .read(appRouterProvider)
            .routerDelegate
            .currentConfiguration
            .uri;
        expect(uri.path, '/login');
        expect(uri.queryParameters['from'], '/owner/profile');
      },
    );

    testWidgets(
      'authenticated owner accessing /admin/profile redirects to /owner/dashboard',
      (WidgetTester tester) async {
        tester.view.physicalSize = _desktopSize;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(
                () => _FakeAuthNotifier(
                  const AuthState.authenticated(
                    user: _ownerUser,
                    token: 'tok-o',
                  ),
                ),
              ),
              ownerRepositoryProvider.overrideWithValue(_FakeOwnerRepository()),
              routerInitialLocationProvider.overrideWithValue('/admin/profile'),
            ],
            child: const BhFinderApp(autoHydrate: false),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Owner Portal'), findsOneWidget);
        expect(find.text('Owner Dashboard'), findsWidgets);
      },
    );

    testWidgets(
      'authenticated admin accessing /owner/profile redirects to /admin/dashboard',
      (WidgetTester tester) async {
        tester.view.physicalSize = _desktopSize;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(
                () => _FakeAuthNotifier(
                  const AuthState.authenticated(
                    user: _adminUser,
                    token: 'tok-a',
                  ),
                ),
              ),
              adminRepositoryProvider.overrideWithValue(_FakeAdminRepository()),
              routerInitialLocationProvider.overrideWithValue('/owner/profile'),
            ],
            child: const BhFinderApp(autoHydrate: false),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Admin Portal'), findsOneWidget);
        expect(find.text('Admin Dashboard'), findsWidgets);
      },
    );

    testWidgets(
      'authenticated owner reaches /owner/profile',
      (WidgetTester tester) async {
        tester.view.physicalSize = _desktopSize;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(
                () => _FakeAuthNotifier(
                  const AuthState.authenticated(
                    user: _ownerUser,
                    token: 'tok-o',
                  ),
                ),
              ),
              routerInitialLocationProvider.overrideWithValue('/owner/profile'),
            ],
            child: const BhFinderApp(autoHydrate: false),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Owner Portal'), findsOneWidget);
        expect(find.text('Account Profile'), findsOneWidget);
        expect(find.text('BOARDING HOUSE OWNER'), findsOneWidget);
        expect(find.text('Personal Information'), findsOneWidget);
      },
    );

    testWidgets(
      'authenticated admin reaches /admin/profile',
      (WidgetTester tester) async {
        tester.view.physicalSize = _desktopSize;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(
                () => _FakeAuthNotifier(
                  const AuthState.authenticated(
                    user: _adminUser,
                    token: 'tok-a',
                  ),
                ),
              ),
              routerInitialLocationProvider.overrideWithValue('/admin/profile'),
            ],
            child: const BhFinderApp(autoHydrate: false),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Admin Portal'), findsOneWidget);
        expect(find.text('Account Profile'), findsOneWidget);
        expect(find.text('ADMINISTRATOR'), findsOneWidget);
        expect(find.text('Change Password'), findsOneWidget);
      },
    );
  });
}
