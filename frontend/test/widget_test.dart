import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bh_finder_web/core/config/app_config.dart';
import 'package:bh_finder_web/core/models/models.dart';
import 'package:bh_finder_web/core/network/api_client.dart';
import 'package:bh_finder_web/core/network/api_exception.dart';
import 'package:bh_finder_web/core/theme/app_theme.dart';
import 'package:bh_finder_web/core/utils/formatters.dart';
import 'package:bh_finder_web/core/widgets/widgets.dart';

void main() {
  group('Formatters & AppConfig', () {
    test('formatPeso formats Philippine Peso amounts cleanly', () {
      expect(formatPeso(2500), '₱2,500');
      expect(formatPeso(3500.0), '₱3,500');
      expect(formatPeso(2500.5, showDecimals: true), '₱2,500.50');
    });

    test('buildWhatsAppUrl normalizes PH numbers correctly', () {
      expect(
        buildWhatsAppUrl('0917-123-4567', 'Hello room!'),
        'https://wa.me/639171234567?text=Hello%20room!',
      );
      expect(
        buildWhatsAppUrl('+63 917 123 4567', 'Hi'),
        'https://wa.me/639171234567?text=Hi',
      );
    });

    test('formatDate parses ISO and MySQL datetimes', () {
      expect(formatDate('2026-12-15 10:30:00'), 'Dec 15, 2026');
      expect(formatDate(null), '—');
    });

    test('AppConfig validates Philippines coordinate bounds', () {
      expect(
        AppConfig.isWithinPhilippines(
          AppConfig.defaultLat,
          AppConfig.defaultLng,
        ),
        isTrue,
      );
      expect(AppConfig.isWithinPhilippines(40.7128, -74.0060), isFalse);
    });
  });

  group('Defensive Model Parsing', () {
    test('UserModel parses roles and initials', () {
      final user = UserModel.fromJson(<String, dynamic>{
        'id': '7',
        'email': 'juan.delacruz@email.com',
        'full_name': 'Juan Dela Cruz',
        'phone': '09171234567',
        'role': 'owner',
        'created_at': '2026-01-10T08:00:00Z',
      });

      expect(user.id, 7);
      expect(user.isOwner, isTrue);
      expect(user.isAdmin, isFalse);
      expect(user.initials, 'JC');
    });

    test('RoomModel handles numeric strings, integer booleans, and nested tier', () {
      final room = RoomModel.fromJson(<String, dynamic>{
        'id': '12',
        'bh_id': '3',
        'room_number': '101',
        'price': '3500.00',
        'capacity': '2',
        'status': 'available',
        'has_wifi': 1,
        'has_ac': '1',
        'has_bathroom': 0,
        'has_kitchen': false,
        'has_parking': '0',
        'tier_classification': <String, dynamic>{
          'assigned_tier': 'MID',
          'quality_score': '3.50',
          'amenity_count': '2',
        },
        'boarding_house': <String, dynamic>{
          'id': 3,
          'name': 'Sunrise Boarding House',
          'city': 'Tandag City',
        },
      });

      expect(room.id, 12);
      expect(room.bhId, 3);
      expect(room.bhName, 'Sunrise Boarding House');
      expect(room.bhCity, 'Tandag City');
      expect(room.price, 3500.0);
      expect(room.capacity, 2);
      expect(room.hasWifi, isTrue);
      expect(room.hasAc, isTrue);
      expect(room.hasBathroom, isFalse);
      expect(room.displayTierLabel, 'STANDARD');
      expect(room.qualityScore, 3.5);
      expect(room.amenityCount, 2);
    });

    test('SearchResponse & RoomSearchResult parse full search payload', () {
      final response = SearchResponse.fromJson(<String, dynamic>{
        'rooms': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 5,
            'bh_id': 2,
            'bh_name': 'Bayview Residences',
            'address': 'Mabua St',
            'city': 'Tandag City',
            'latitude': '9.06580000',
            'longitude': '126.19790000',
            'room_number': 'A1',
            'price': '2800.00',
            'capacity': 1,
            'status': 'available',
            'has_wifi': 1,
            'has_ac': 0,
            'has_bathroom': 1,
            'has_kitchen': 0,
            'has_parking': 1,
            'tier': 'HIGH',
            'tier_label': 'PREMIUM',
            'match_score': '100',
            'badge_level': 'perfect',
            'score_breakdown': <String, dynamic>{
              'price_score': '100',
              'location_score': '100',
              'amenity_score': '100',
            },
          },
        ],
        'applied_filters': <String, dynamic>{
          'city': 'Tandag City',
          'max_budget': '3500',
          'wifi': true,
        },
        'meta': <String, dynamic>{
          'current_page': 1,
          'per_page': 10,
          'total': 1,
          'last_page': 1,
        },
      });

      expect(response.rooms.length, 1);
      expect(response.rooms.first.matchScore, 100.0);
      expect(response.rooms.first.scoreBreakdown.amenityScore, 100.0);
      expect(response.appliedFilters.city, 'Tandag City');
      expect(response.appliedFilters.maxBudget, 3500);
      expect(response.meta.total, 1);
    });

    test('ApiException parses Laravel 422 validation errors', () {
      final ex = ApiException.fromResponseData(
        <String, dynamic>{
          'success': false,
          'message': 'Validation failed',
          'errors': <String, dynamic>{
            'email': <String>['The email has already been taken.'],
          },
        },
        statusCode: 422,
      );

      expect(ex.isValidationError, isTrue);
      expect(ex.firstErrorFor('email'), 'The email has already been taken.');
    });

    test('ApiClient creates web-safe MultipartFile from bytes', () {
      final file = ApiClient.multipartFileFromBytes(
        bytes: Uint8List.fromList(<int>[1, 2, 3, 4]),
        filename: 'room_photo.png',
      );
      expect(file.filename, 'room_photo.png');
      expect(file.contentType?.mimeType, 'image/png');
    });
  });

  group('Reusable Core Widgets', () {
    testWidgets('Badges, StatKpiCard, and BrandNavbar render cleanly',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              appBar: BrandNavbar(currentPath: '/'),
              body: SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    TierBadge(tier: 'HIGH'),
                    SizedBox(height: 8),
                    MatchScoreBadge(matchScore: 100, badgeLevel: 'perfect'),
                    SizedBox(height: 8),
                    RoomStatusBadge(status: 'available'),
                    SizedBox(height: 8),
                    AmenityChipList(
                      hasWifi: true,
                      hasAc: true,
                      hasBathroom: false,
                      hasKitchen: false,
                      hasParking: true,
                    ),
                    SizedBox(height: 12),
                    StatKpiCard(
                      icon: Icons.home_work_rounded,
                      label: 'Boarding Houses',
                      value: '12',
                      subBadgeText: 'Active',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('BH FINDER'), findsOneWidget);
      expect(find.text('PREMIUM'), findsOneWidget);
      expect(find.text('100% Match'), findsOneWidget);
      expect(find.text('Available'), findsOneWidget);
      expect(find.text('WiFi'), findsOneWidget);
      expect(find.text('AC'), findsOneWidget);
      expect(find.text('Parking'), findsOneWidget);
      expect(find.text('Boarding Houses'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
    });
  });
}
