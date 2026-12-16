import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/models/map_models.dart';
import '../../core/models/search_models.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/widgets.dart';
import 'public_repository.dart';

/// Executive interactive boarding house map explorer with warm-ivory left
/// filter sidebar (desktop) / bottom sheet (mobile), deep-pine and burnished-
/// terracotta numbered markers, and an architectural floating detail card.
class MapExplorerScreen extends ConsumerStatefulWidget {
  const MapExplorerScreen({super.key});

  @override
  ConsumerState<MapExplorerScreen> createState() => _MapExplorerScreenState();
}

class _MapExplorerScreenState extends ConsumerState<MapExplorerScreen> {
  static const String _allCitiesValue = 'All Cities';

  final MapController _mapController = MapController();
  final ValueNotifier<int> _sheetSyncNotifier = ValueNotifier<int>(0);

  Timer? _priceDebounce;
  int _requestSequence = 0;
  bool _mapReady = false;
  bool _initializedBounds = false;

  // Data state
  List<MapBoardingHouse> _boardingHouses = const <MapBoardingHouse>[];
  List<String> _cities = List<String>.from(AppConfig.knownCities);
  MapCenter _defaultCenter = const MapCenter(
    lat: AppConfig.defaultLat,
    lng: AppConfig.defaultLng,
  );
  double _minPriceBound = 0;
  double _maxPriceBound = 10000;

  bool _isInitialLoading = true;
  bool _isRefreshing = false;
  Object? _error;

  // Filter state
  String _selectedCity = _allCitiesValue;
  double _selectedMaxPrice = 10000;
  bool _priceFilterModified = false;
  String _status = 'all'; // 'all' | 'available'
  bool _wifi = false;
  bool _ac = false;
  bool _bathroom = false;
  bool _kitchen = false;
  bool _parking = false;

  // Active marker selection
  MapBoardingHouse? _selectedHouse;

  @override
  void initState() {
    super.initState();
    _fetchMapData(initial: true);
  }

  @override
  void dispose() {
    _priceDebounce?.cancel();
    _sheetSyncNotifier.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _notifySheet() {
    _sheetSyncNotifier.value++;
  }

  int get _activeFilterCount {
    int count = 0;
    if (_selectedCity != _allCitiesValue) count++;
    if (_priceFilterModified && _selectedMaxPrice < _maxPriceBound) count++;
    if (_status == 'available') count++;
    if (_wifi) count++;
    if (_ac) count++;
    if (_bathroom) count++;
    if (_kitchen) count++;
    if (_parking) count++;
    return count;
  }

  bool _hasValidCoords(MapBoardingHouse bh) {
    final lat = bh.latitude;
    final lng = bh.longitude;
    if (lat == null || lng == null) return false;
    return lat.abs() > 0.0001 || lng.abs() > 0.0001;
  }

  List<MapBoardingHouse> get _mappedHouses =>
      _boardingHouses.where(_hasValidCoords).toList();

  List<_NumberedBhMarker> _buildMarkers() {
    final houses = _mappedHouses;
    final coordCounts = <String, int>{};
    final result = <_NumberedBhMarker>[];

    for (int i = 0; i < houses.length; i++) {
      final house = houses[i];
      final baseLat = house.latitude!;
      final baseLng = house.longitude!;
      final coordKey =
          '${baseLat.toStringAsFixed(5)},${baseLng.toStringAsFixed(5)}';
      final occurrence = coordCounts[coordKey] ?? 0;
      coordCounts[coordKey] = occurrence + 1;

      LatLng point;
      if (occurrence == 0) {
        point = LatLng(baseLat, baseLng);
      } else {
        // Deterministic spiral offset so overlapping boarding houses at the
        // same coordinates remain individually selectable.
        final angle = occurrence * 1.15;
        final radius = 0.00009 * (1 + (occurrence ~/ 6));
        point = LatLng(
          baseLat + math.cos(angle) * radius,
          baseLng + math.sin(angle) * radius,
        );
      }

      result.add(
        _NumberedBhMarker(
          number: i + 1,
          house: house,
          point: point,
        ),
      );
    }

    return result;
  }

  Future<void> _fetchMapData({bool initial = false}) async {
    final requestId = ++_requestSequence;

    setState(() {
      if (initial) {
        _isInitialLoading = true;
      } else {
        _isRefreshing = true;
      }
      _error = null;
    });
    _notifySheet();

    try {
      final response =
          await ref.read(publicRepositoryProvider).getMapBoardingHouses(
                city: _selectedCity == _allCitiesValue ? null : _selectedCity,
                maxPrice: _priceFilterModified
                    ? _selectedMaxPrice.round()
                    : null,
                status: _status,
                wifi: _wifi,
                ac: _ac,
                bathroom: _bathroom,
                kitchen: _kitchen,
                parking: _parking,
              );

      if (!mounted || requestId != _requestSequence) return;

      // Preserve global city options & slider bounds from the first unfiltered load.
      if (!_initializedBounds) {
        final rawMin = response.priceBounds.min;
        final rawMax = response.priceBounds.max;
        final roundedMin = (rawMin / 100).floor() * 100.0;
        double roundedMax = (rawMax / 100).ceil() * 100.0;
        if (roundedMax <= roundedMin) {
          roundedMax = roundedMin + 5000.0;
        }

        _minPriceBound = roundedMin.clamp(0.0, roundedMax - 100.0);
        _maxPriceBound = roundedMax;
        _selectedMaxPrice = _maxPriceBound;
        _defaultCenter = response.defaultCenter;

        if (response.cities.isNotEmpty) {
          final seen = <String>{};
          final cleaned = <String>[];
          for (final city in response.cities) {
            final trimmed = city.trim();
            if (trimmed.isNotEmpty && seen.add(trimmed)) {
              cleaned.add(trimmed);
            }
          }
          if (cleaned.isNotEmpty) {
            _cities = cleaned;
          }
        }
        _initializedBounds = true;
      }

      // Defensive client-side consistency checks.
      final filtered = response.boardingHouses.where((bh) {
        if (_status == 'available' && bh.availableRooms <= 0) return false;
        if (_wifi && !bh.hasWifi) return false;
        if (_ac && !bh.hasAc) return false;
        if (_bathroom && !bh.hasBathroom) return false;
        if (_kitchen && !bh.hasKitchen) return false;
        if (_parking && !bh.hasParking) return false;
        return true;
      }).toList();

      final refreshedSelection = _selectedHouse == null
          ? null
          : filtered.where((bh) => bh.id == _selectedHouse!.id).firstOrNull;

      setState(() {
        _boardingHouses = filtered;
        _selectedHouse = refreshedSelection;
        _isInitialLoading = false;
        _isRefreshing = false;
        _error = null;
      });
      _notifySheet();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _fitMapToMarkers();
        }
      });
    } catch (error) {
      if (!mounted || requestId != _requestSequence) return;
      setState(() {
        _isInitialLoading = false;
        _isRefreshing = false;
        _error = error;
      });
      _notifySheet();
    }
  }

  void _onCityChanged(String? city) {
    final next = city ?? _allCitiesValue;
    if (next == _selectedCity) return;
    setState(() {
      _selectedCity = next;
      _selectedHouse = null;
    });
    _notifySheet();
    _fetchMapData();
  }

  void _onMaxPriceChanged(double value) {
    final stepped = ((value / 100).round() * 100.0)
        .clamp(_minPriceBound, _maxPriceBound);
    setState(() {
      _selectedMaxPrice = stepped;
      _priceFilterModified = stepped < _maxPriceBound;
    });
    _notifySheet();

    _priceDebounce?.cancel();
    _priceDebounce = Timer(const Duration(milliseconds: 240), () {
      if (mounted) {
        _fetchMapData();
      }
    });
  }

  void _onStatusChanged(String? next) {
    if (next == null || next == _status) return;
    setState(() {
      _status = next;
      _selectedHouse = null;
    });
    _notifySheet();
    _fetchMapData();
  }

  void _toggleAmenity({
    bool? wifi,
    bool? ac,
    bool? bathroom,
    bool? kitchen,
    bool? parking,
  }) {
    setState(() {
      if (wifi != null) _wifi = wifi;
      if (ac != null) _ac = ac;
      if (bathroom != null) _bathroom = bathroom;
      if (kitchen != null) _kitchen = kitchen;
      if (parking != null) _parking = parking;
      _selectedHouse = null;
    });
    _notifySheet();
    _fetchMapData();
  }

  void _resetFilters() {
    _priceDebounce?.cancel();
    setState(() {
      _selectedCity = _allCitiesValue;
      _selectedMaxPrice = _maxPriceBound;
      _priceFilterModified = false;
      _status = 'all';
      _wifi = false;
      _ac = false;
      _bathroom = false;
      _kitchen = false;
      _parking = false;
      _selectedHouse = null;
    });
    _notifySheet();
    _fetchMapData();
  }

  void _fitMapToMarkers() {
    if (!_mapReady) return;
    final markers = _buildMarkers();
    if (markers.isEmpty) {
      _safeMoveMap(
        LatLng(_defaultCenter.lat, _defaultCenter.lng),
        AppConfig.defaultZoom,
      );
      return;
    }

    if (markers.length == 1) {
      _safeMoveMap(markers.first.point, 15.0);
      return;
    }

    final points = markers.map((m) => m.point).toList();
    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;
    for (final p in points) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }

    if ((maxLat - minLat).abs() < 1e-5 && (maxLng - minLng).abs() < 1e-5) {
      _safeMoveMap(points.first, 15.0);
      return;
    }

    try {
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: LatLngBounds.fromPoints(points),
          padding: const EdgeInsets.all(56),
          maxZoom: 16.0,
        ),
      );
    } catch (_) {
      _safeMoveMap(points.first, 14.0);
    }
  }

  void _safeMoveMap(LatLng center, double zoom) {
    if (!_mapReady) return;
    try {
      _mapController.move(center, zoom);
    } catch (_) {
      // Ignore if map not mounted yet.
    }
  }

  void _zoomBy(double delta) {
    if (!_mapReady) return;
    try {
      final nextZoom = (_mapController.camera.zoom + delta).clamp(5.0, 19.0);
      _mapController.move(_mapController.camera.center, nextZoom);
    } catch (_) {
      // Ignore if map not mounted yet.
    }
  }

  void _selectBoardingHouse(MapBoardingHouse house, {LatLng? markerPoint}) {
    setState(() {
      _selectedHouse = house;
    });
    if (_hasValidCoords(house) && _mapReady) {
      double zoom = 15.0;
      try {
        zoom = _mapController.camera.zoom < 14.5
            ? 15.0
            : _mapController.camera.zoom;
      } catch (_) {
        zoom = 15.0;
      }
      _safeMoveMap(
        markerPoint ?? LatLng(house.latitude!, house.longitude!),
        zoom,
      );
    }
  }

  void _viewMatchingRooms(MapBoardingHouse house) {
    final rawBudget = _selectedMaxPrice.round() > 0
        ? _selectedMaxPrice.round()
        : (house.maxPrice > 0 ? house.maxPrice.round() : 5000);
    final budget = rawBudget.clamp(100, 999999);

    final filters = SearchFilters(
      city: house.city,
      maxBudget: budget,
      wifi: _wifi,
      ac: _ac,
      bathroom: _bathroom,
      kitchen: _kitchen,
      parking: _parking,
      page: 1,
    );

    context.go(
      buildSearchRoute(
        filters,
        fromMap: true,
        onlyActiveAmenities: true,
      ),
    );
  }

  Future<void> _contactBoardingHouseViaWhatsApp(MapBoardingHouse house) async {
    final message =
        "Hi, I'm interested in available rooms at ${house.name} in ${house.city} from BH FINDER!";
    final url = buildWhatsAppUrl(house.contactNumber ?? '', message);
    final uri = Uri.parse(url);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              house.contactNumber != null &&
                      house.contactNumber!.trim().isNotEmpty
                  ? 'Could not launch WhatsApp. Contact: ${house.contactNumber}'
                  : 'Could not launch WhatsApp automatically.',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              house.contactNumber != null &&
                      house.contactNumber!.trim().isNotEmpty
                  ? 'Unable to open WhatsApp. Reach out at ${house.contactNumber}.'
                  : 'Unable to open WhatsApp right now.',
            ),
          ),
        );
      }
    }
  }

  void _openMobileFiltersSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        side: BorderSide(color: AppColors.border),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.78,
          minChildSize: 0.45,
          maxChildSize: 0.92,
          expand: false,
          builder: (context, scrollController) {
            return ValueListenableBuilder<int>(
              valueListenable: _sheetSyncNotifier,
              builder: (context, _, _) {
                return Column(
                  children: <Widget>[
                    const SizedBox(height: 10),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.borderStrong,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
                      child: Row(
                        children: <Widget>[
                          const Icon(
                            Icons.tune_rounded,
                            color: AppColors.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Explore Map',
                            style: AppTypography.display(
                              20,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: () => Navigator.of(sheetContext).pop(),
                            icon: const Icon(Icons.close_rounded),
                            tooltip: 'Close filters',
                          ),
                        ],
                      ),
                    ),
                    const Divider(color: AppColors.border, height: 1),
                    Expanded(
                      child: SingleChildScrollView(
                        controller: scrollController,
                        padding: const EdgeInsets.all(20),
                        child: _buildFilterControls(
                          context,
                          showHeader: false,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                      decoration: const BoxDecoration(
                        color: AppColors.surface,
                        border: Border(top: BorderSide(color: AppColors.border)),
                      ),
                      child: GradientButton(
                        label:
                            'Show ${_mappedHouses.length} Boarding Houses',
                        fullWidth: true,
                        height: 46,
                        borderRadius: 10,
                        onPressed: () => Navigator.of(sheetContext).pop(),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: BrandNavbar(
        currentPath: '/map',
        height: 62,
        onNavigate: (route) => context.go(route),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = constraints.maxWidth >= 768;

          if (_isInitialLoading) {
            return const LoadingView(
              message: 'Loading boarding house locations on the map...',
            );
          }

          if (_error != null && _boardingHouses.isEmpty) {
            return ErrorStateView(
              title: 'Unable to load map explorer',
              error: _error,
              onRetry: () => _fetchMapData(initial: true),
            );
          }

          if (isDesktop) {
            return Row(
              children: <Widget>[
                Container(
                  width: 310,
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceElevated,
                    border: Border(right: BorderSide(color: AppColors.border)),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: _buildFilterControls(context, showHeader: true),
                  ),
                ),
                Expanded(
                  child: _buildMapCanvas(context, isDesktop: true),
                ),
              ],
            );
          }

          return _buildMapCanvas(context, isDesktop: false);
        },
      ),
    );
  }

  Widget _buildFilterControls(
    BuildContext context, {
    required bool showHeader,
  }) {
    final cityOptions = <String>[_allCitiesValue, ..._cities];
    final effectiveCity = cityOptions.contains(_selectedCity)
        ? _selectedCity
        : _allCitiesValue;

    final span = (_maxPriceBound - _minPriceBound).clamp(100.0, 1000000.0);
    final divisions = (span / 100).round().clamp(1, 500);
    final mappedCount = _mappedHouses.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (showHeader) ...<Widget>[
          Row(
            children: <Widget>[
              Container(width: 16, height: 2, color: AppColors.secondary),
              const SizedBox(width: 8),
              Text(
                'LIVE DIRECTORY',
                style: AppTypography.eyebrow(size: 10.5),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Explore Map',
                  style: AppTypography.display(
                    23,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    height: 1.12,
                  ),
                ),
              ),
              if (_activeFilterCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryLight,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: AppColors.secondary.withValues(alpha: 0.30),
                    ),
                  ),
                  child: Text(
                    '$_activeFilterCount ACTIVE',
                    style: AppTypography.mono(
                      10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.secondaryDark,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],

        // Deep Pine Result Count Pill
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.primaryDark),
          ),
          child: Row(
            children: <Widget>[
              const Icon(
                Icons.location_on_outlined,
                color: AppColors.scaffoldBackground,
                size: 17,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: <InlineSpan>[
                      TextSpan(
                        text: '$mappedCount ',
                        style: AppTypography.mono(
                          14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const TextSpan(
                        text: 'Boarding Houses Found',
                        style: TextStyle(
                          fontFamily: AppTypography.bodyFamily,
                          color: AppColors.scaffoldBackground,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_isRefreshing)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.scaffoldBackground,
                  ),
                ),
            ],
          ),
        ),

        const SizedBox(height: 20),
        const Divider(color: AppColors.divider, height: 1),
        const SizedBox(height: 18),

        // Location Filter Section
        const _FilterSectionLabel(title: 'Location'),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          key: ValueKey<String>(
            'map_city_${cityOptions.join('|')}_$effectiveCity',
          ),
          initialValue: effectiveCity,
          isExpanded: true,
          decoration: const InputDecoration(
            filled: true,
            fillColor: AppColors.surface,
            prefixIcon: Icon(
              Icons.location_city_rounded,
              size: 18,
              color: AppColors.primary,
            ),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
          items: cityOptions.map((city) {
            return DropdownMenuItem<String>(
              value: city,
              child: Text(city, overflow: TextOverflow.ellipsis),
            );
          }).toList(),
          onChanged: _onCityChanged,
        ),

        const SizedBox(height: 20),
        const Divider(color: AppColors.divider, height: 1),
        const SizedBox(height: 18),

        // Max Monthly Budget Section
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: <Widget>[
            const _FilterSectionLabel(title: 'Max Monthly Budget'),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.25),
                ),
              ),
              child: Text(
                '${formatPeso(_selectedMaxPrice)}/mo',
                style: AppTypography.mono(
                  12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: AppColors.primary,
            inactiveTrackColor: AppColors.border,
            thumbColor: AppColors.primary,
            overlayColor: AppColors.primary.withValues(alpha: 0.14),
            trackHeight: 4,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7.5),
          ),
          child: Slider(
            value: _selectedMaxPrice.clamp(_minPriceBound, _maxPriceBound),
            min: _minPriceBound,
            max: _maxPriceBound,
            divisions: divisions,
            label: formatPeso(_selectedMaxPrice),
            onChanged: _onMaxPriceChanged,
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              formatPeso(_minPriceBound),
              style: AppTypography.mono(
                11,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
            Text(
              formatPeso(_maxPriceBound),
              style: AppTypography.mono(
                11,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),

        const SizedBox(height: 18),
        const Divider(color: AppColors.divider, height: 1),
        const SizedBox(height: 18),

        // Availability Section
        const _FilterSectionLabel(title: 'Availability'),
        const SizedBox(height: 8),
        RadioGroup<String>(
          groupValue: _status,
          onChanged: _onStatusChanged,
          child: Column(
            children: <Widget>[
              _StatusRadioTile(
                value: 'all',
                selected: _status == 'all',
                title: 'All Rooms',
                subtitle: 'Show every boarding house',
                onTap: () => _onStatusChanged('all'),
              ),
              const SizedBox(height: 8),
              _StatusRadioTile(
                value: 'available',
                selected: _status == 'available',
                title: 'Available Only',
                subtitle: 'Only properties with vacant rooms',
                onTap: () => _onStatusChanged('available'),
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),
        const Divider(color: AppColors.divider, height: 1),
        const SizedBox(height: 18),

        // Amenities Section (AND logic)
        const Wrap(
          spacing: 6,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            _FilterSectionLabel(title: 'Amenities'),
            Text(
              '(must include all)',
              style: TextStyle(
                fontFamily: AppTypography.bodyFamily,
                fontSize: 11.5,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        _AmenityCheckboxRow(
          label: 'WiFi',
          icon: Icons.wifi_rounded,
          value: _wifi,
          onChanged: (v) => _toggleAmenity(wifi: v ?? false),
        ),
        _AmenityCheckboxRow(
          label: 'Air Conditioning (AC)',
          icon: Icons.ac_unit_rounded,
          value: _ac,
          onChanged: (v) => _toggleAmenity(ac: v ?? false),
        ),
        _AmenityCheckboxRow(
          label: 'Private Bathroom',
          icon: Icons.bathtub_outlined,
          value: _bathroom,
          onChanged: (v) => _toggleAmenity(bathroom: v ?? false),
        ),
        _AmenityCheckboxRow(
          label: 'Kitchen Access',
          icon: Icons.kitchen_rounded,
          value: _kitchen,
          onChanged: (v) => _toggleAmenity(kitchen: v ?? false),
        ),
        _AmenityCheckboxRow(
          label: 'Parking Space',
          icon: Icons.local_parking_rounded,
          value: _parking,
          onChanged: (v) => _toggleAmenity(parking: v ?? false),
        ),

        const SizedBox(height: 20),
        const Divider(color: AppColors.divider, height: 1),
        const SizedBox(height: 16),

        // Reset Filters Button
        SizedBox(
          height: 44,
          child: OutlinedButton.icon(
            onPressed: _activeFilterCount > 0 ? _resetFilters : null,
            icon: const Icon(Icons.restart_alt_rounded, size: 17),
            label: const Text('Reset Filters'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              backgroundColor: AppColors.surface,
              side: BorderSide(
                color: _activeFilterCount > 0
                    ? AppColors.borderStrong
                    : AppColors.border,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMapCanvas(BuildContext context, {required bool isDesktop}) {
    final markers = _buildMarkers();
    final initialCenter = markers.isNotEmpty
        ? markers.first.point
        : LatLng(_defaultCenter.lat, _defaultCenter.lng);

    return Stack(
      children: <Widget>[
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: initialCenter,
            initialZoom: markers.length == 1 ? 15.0 : AppConfig.defaultZoom,
            minZoom: 5.0,
            maxZoom: 19.0,
            onMapReady: () {
              _mapReady = true;
              _fitMapToMarkers();
            },
            onTap: (_, _) {
              if (_selectedHouse != null) {
                setState(() => _selectedHouse = null);
              }
            },
          ),
          children: <Widget>[
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.bhfinder.bh_finder_web',
            ),
            MarkerLayer(
              markers: markers.map(_buildMarker).toList(),
            ),
          ],
        ),

        // Mobile floating top controls + stacked status/empty banners
        if (!isDesktop)
          Positioned(
            top: 12,
            left: 12,
            right: 60,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    Material(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        onTap: _openMobileFiltersSheet,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.borderStrong),
                            boxShadow: AppShadows.card,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const Icon(
                                Icons.tune_rounded,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 6),
                              const Text(
                                'Filters',
                                style: TextStyle(
                                  fontFamily: AppTypography.bodyFamily,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              if (_activeFilterCount > 0) ...<Widget>[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1.5,
                                  ),
                                  decoration: const BoxDecoration(
                                    color: AppColors.secondary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '$_activeFilterCount',
                                    style: AppTypography.mono(
                                      10.5,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color:
                            AppColors.surfaceElevated.withValues(alpha: 0.96),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                        boxShadow: AppShadows.card,
                      ),
                      child: Text.rich(
                        TextSpan(
                          children: <InlineSpan>[
                            TextSpan(
                              text: '${markers.length} ',
                              style: AppTypography.mono(
                                12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            const TextSpan(
                              text: 'Boarding Houses Found',
                              style: TextStyle(
                                fontFamily: AppTypography.bodyFamily,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (_isRefreshing) ...<Widget>[
                  const SizedBox(height: 8),
                  _buildRefreshingNotice(),
                ] else if (markers.isEmpty) ...<Widget>[
                  const SizedBox(height: 8),
                  _buildEmptyMarkersNotice(),
                ],
              ],
            ),
          )
        else if (_isRefreshing)
          Positioned(
            top: 14,
            left: 14,
            child: _buildRefreshingNotice(),
          )
        else if (markers.isEmpty)
          Positioned(
            top: 16,
            left: 16,
            right: 64,
            child: Align(
              alignment: Alignment.topLeft,
              child: _buildEmptyMarkersNotice(),
            ),
          ),

        // Map zoom & fit controls
        Positioned(
          top: 12,
          right: 12,
          child: Column(
            children: <Widget>[
              _MapToolButton(
                icon: Icons.add_rounded,
                tooltip: 'Zoom in',
                onPressed: () => _zoomBy(1),
              ),
              const SizedBox(height: 6),
              _MapToolButton(
                icon: Icons.remove_rounded,
                tooltip: 'Zoom out',
                onPressed: () => _zoomBy(-1),
              ),
              const SizedBox(height: 6),
              _MapToolButton(
                icon: Icons.center_focus_strong_rounded,
                tooltip: 'Fit all markers',
                onPressed: _fitMapToMarkers,
              ),
            ],
          ),
        ),

        // Floating detail card when a boarding house marker is selected
        if (_selectedHouse != null)
          Positioned(
            left: isDesktop ? 20 : 12,
            right: isDesktop ? null : 12,
            bottom: 18,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: isDesktop ? 452 : double.infinity,
              ),
              child: _BoardingHouseDetailCard(
                house: _selectedHouse!,
                onClose: () => setState(() => _selectedHouse = null),
                onContactWhatsApp: () =>
                    _contactBoardingHouseViaWhatsApp(_selectedHouse!),
                onViewMatchingRooms: () =>
                    _viewMatchingRooms(_selectedHouse!),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildRefreshingNotice() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.primary,
            ),
          ),
          SizedBox(width: 8),
          Text(
            'Updating map...',
            style: TextStyle(
              fontFamily: AppTypography.bodyFamily,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyMarkersNotice() {
    return Container(
      constraints: const BoxConstraints(maxWidth: 410),
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 11,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.warning.withValues(alpha: 0.55),
        ),
        boxShadow: AppShadows.elevated,
      ),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.location_off_outlined,
            color: AppColors.warningDark,
            size: 19,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'No boarding houses match the current filters.',
              style: TextStyle(
                fontFamily: AppTypography.bodyFamily,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          TextButton(
            onPressed: _resetFilters,
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  Marker _buildMarker(_NumberedBhMarker item) {
    final house = item.house;
    final number = item.number;
    final isSelected = _selectedHouse?.id == house.id;
    return Marker(
      point: item.point,
      width: isSelected ? 48 : 36,
      height: isSelected ? 48 : 36,
      child: GestureDetector(
        onTap: () => _selectBoardingHouse(house, markerPoint: item.point),
        child: Tooltip(
          message: '${house.name} (${house.availableRooms} available)',
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 165),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected ? AppColors.secondary : AppColors.primary,
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white,
                width: isSelected ? 3.2 : 2.3,
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: (isSelected
                          ? AppColors.secondaryDark
                          : AppColors.darkSurfaceDeep)
                      .withValues(alpha: isSelected ? 0.45 : 0.30),
                  blurRadius: isSelected ? 16 : 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Text(
              '$number',
              style: AppTypography.mono(
                isSelected ? 14 : 12.5,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NumberedBhMarker {
  const _NumberedBhMarker({
    required this.number,
    required this.house,
    required this.point,
  });

  final int number;
  final MapBoardingHouse house;
  final LatLng point;
}

class _FilterSectionLabel extends StatelessWidget {
  const _FilterSectionLabel({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontFamily: AppTypography.bodyFamily,
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
        letterSpacing: 0.1,
      ),
    );
  }
}

class _StatusRadioTile extends StatelessWidget {
  const _StatusRadioTile({
    required this.value,
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String value;
  final bool selected;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryLight : AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.3 : 1.0,
          ),
        ),
        child: Row(
          children: <Widget>[
            Radio<String>(
              value: value,
              visualDensity: VisualDensity.compact,
              activeColor: AppColors.primary,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: AppTypography.bodyFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? AppColors.primaryDark
                          : AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontFamily: AppTypography.bodyFamily,
                      fontSize: 11.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AmenityCheckboxRow extends StatelessWidget {
  const _AmenityCheckboxRow({
    required this.label,
    required this.icon,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final IconData icon;
  final bool value;
  final ValueChanged<bool?> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2.5),
        child: Row(
          children: <Widget>[
            Checkbox(
              value: value,
              onChanged: onChanged,
              visualDensity: VisualDensity.compact,
            ),
            Icon(
              icon,
              size: 16,
              color: value ? AppColors.primary : AppColors.textMuted,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: AppTypography.bodyFamily,
                  fontSize: 13,
                  fontWeight: value ? FontWeight.w600 : FontWeight.w500,
                  color: value ? AppColors.textPrimary : AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BoardingHouseDetailCard extends StatelessWidget {
  const _BoardingHouseDetailCard({
    required this.house,
    required this.onClose,
    required this.onContactWhatsApp,
    required this.onViewMatchingRooms,
  });

  final MapBoardingHouse house;
  final VoidCallback onClose;
  final VoidCallback onContactWhatsApp;
  final VoidCallback onViewMatchingRooms;

  String get _priceRangeValue {
    if (house.minPrice <= 0 && house.maxPrice <= 0) {
      return 'Upon inquiry';
    }
    if ((house.maxPrice - house.minPrice).abs() < 1) {
      return formatPeso(house.minPrice);
    }
    return '${formatPeso(house.minPrice)} – ${formatPeso(house.maxPrice)}';
  }

  bool get _hasPriceRange => house.minPrice > 0 || house.maxPrice > 0;

  @override
  Widget build(BuildContext context) {
    final hasAvailable = house.availableRooms > 0;
    final locationParts = <String>[
      house.address,
      if (house.barangay != null && house.barangay!.trim().isNotEmpty)
        house.barangay!.trim(),
      house.city,
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.floating,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stackActions = constraints.maxWidth < 430;

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // Property Title + Close
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.primaryDark),
                    ),
                    child: const Icon(
                      Icons.home_work_outlined,
                      color: AppColors.scaffoldBackground,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          house.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.display(
                            18,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: <Widget>[
                            const Icon(
                              Icons.place_outlined,
                              size: 14,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                locationParts.join(', '),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: AppTypography.bodyFamily,
                                  fontSize: 12.2,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: onClose,
                    tooltip: 'Close details',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),
              const Divider(color: AppColors.divider, height: 1),
              const SizedBox(height: 12),

              // Mono Price Range + Availability Pill
              Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text.rich(
                    TextSpan(
                      children: <InlineSpan>[
                        TextSpan(
                          text: _priceRangeValue,
                          style: AppTypography.mono(
                            15.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        if (_hasPriceRange)
                          TextSpan(
                            text: ' /mo',
                            style: AppTypography.mono(
                              11.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4.5,
                    ),
                    decoration: BoxDecoration(
                      color: hasAvailable
                          ? AppColors.successLight
                          : AppColors.warningLight,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: (hasAvailable
                                ? AppColors.success
                                : AppColors.warning)
                            .withValues(alpha: 0.30),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: hasAvailable
                                ? AppColors.success
                                : AppColors.warning,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${house.availableRooms} available / ${house.totalRooms} total',
                          style: AppTypography.mono(
                            11,
                            fontWeight: FontWeight.w700,
                            color: hasAvailable
                                ? AppColors.successDark
                                : AppColors.warningDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // Contact number
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.phone_outlined,
                    size: 14,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      (house.contactNumber != null &&
                              house.contactNumber!.trim().isNotEmpty)
                          ? house.contactNumber!.trim()
                          : 'No contact number listed',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: (house.contactNumber != null &&
                              house.contactNumber!.trim().isNotEmpty)
                          ? AppTypography.mono(
                              12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            )
                          : const TextStyle(
                              fontFamily: AppTypography.bodyFamily,
                              fontSize: 12.5,
                              color: AppColors.textMuted,
                            ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // Amenities
              AmenityChipList(
                hasWifi: house.hasWifi,
                hasAc: house.hasAc,
                hasBathroom: house.hasBathroom,
                hasKitchen: house.hasKitchen,
                hasParking: house.hasParking,
                compact: true,
              ),

              const SizedBox(height: 14),

              // Deep Pine WhatsApp + Botanical Emerald View Matching Rooms CTAs
              if (stackActions) ...<Widget>[
                GradientButton(
                  label: 'Contact via WhatsApp',
                  icon: Icons.chat_rounded,
                  gradient: AppGradients.brandGradient,
                  fullWidth: true,
                  height: 41,
                  borderRadius: 10,
                  onPressed: onContactWhatsApp,
                ),
                const SizedBox(height: 8),
                GradientButton(
                  label: 'View Matching Rooms',
                  icon: Icons.search_rounded,
                  gradient: AppGradients.emeraldGradient,
                  fullWidth: true,
                  height: 41,
                  borderRadius: 10,
                  onPressed: onViewMatchingRooms,
                ),
              ] else
                Row(
                  children: <Widget>[
                    Expanded(
                      child: GradientButton(
                        label: 'Contact via WhatsApp',
                        icon: Icons.chat_rounded,
                        gradient: AppGradients.brandGradient,
                        height: 42,
                        borderRadius: 10,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        onPressed: onContactWhatsApp,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GradientButton(
                        label: 'View Matching Rooms',
                        icon: Icons.search_rounded,
                        gradient: AppGradients.emeraldGradient,
                        height: 42,
                        borderRadius: 10,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        onPressed: onViewMatchingRooms,
                      ),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}

class _MapToolButton extends StatelessWidget {
  const _MapToolButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(10),
        child: Tooltip(
          message: tooltip,
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.borderStrong),
              boxShadow: AppShadows.card,
            ),
            child: Icon(icon, size: 19, color: AppColors.primary),
          ),
        ),
      ),
    );
  }
}
