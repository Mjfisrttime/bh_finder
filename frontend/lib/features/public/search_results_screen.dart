import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/models/search_models.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/widgets.dart';
import 'public_repository.dart';

/// AI-powered boarding house room search results screen with architectural
/// split-screen listing + interactive map, pine/terracotta numbered markers,
/// click telemetry, WhatsApp CTA, and tabular-mono pagination.
class SearchResultsScreen extends ConsumerStatefulWidget {
  const SearchResultsScreen({
    super.key,
    required this.initialFilters,
    this.fromMap = false,
  });

  final SearchFilters initialFilters;
  final bool fromMap;

  @override
  ConsumerState<SearchResultsScreen> createState() =>
      _SearchResultsScreenState();
}

class _SearchResultsScreenState extends ConsumerState<SearchResultsScreen> {
  final MapController _mapController = MapController();
  final ScrollController _listScrollController = ScrollController();
  final Map<int, GlobalKey> _cardKeys = <int, GlobalKey>{};

  late SearchFilters _activeFilters;
  SearchResponse? _response;
  bool _isLoading = true;
  Object? _error;
  int _requestSequence = 0;

  bool _mapReady = false;
  bool _showMobileMap = false;
  int? _selectedRoomId;
  int? _hoveredRoomId;
  RoomSearchResult? _selectedMarkerRoom;
  Timer? _hoverPanDebounce;

  @override
  void initState() {
    super.initState();
    _activeFilters = widget.initialFilters;
    _fetchSearchResults(_activeFilters);
  }

  @override
  void didUpdateWidget(covariant SearchResultsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_filtersEqual(oldWidget.initialFilters, widget.initialFilters) ||
        oldWidget.fromMap != widget.fromMap) {
      _activeFilters = widget.initialFilters;
      _fetchSearchResults(_activeFilters);
    }
  }

  @override
  void dispose() {
    _hoverPanDebounce?.cancel();
    _listScrollController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  bool _filtersEqual(SearchFilters a, SearchFilters b) {
    return a.city == b.city &&
        a.maxBudget == b.maxBudget &&
        a.wifi == b.wifi &&
        a.ac == b.ac &&
        a.bathroom == b.bathroom &&
        a.kitchen == b.kitchen &&
        a.parking == b.parking &&
        a.page == b.page &&
        a.perPage == b.perPage &&
        a.cityOnly == b.cityOnly;
  }

  Future<void> _fetchSearchResults(SearchFilters filters) async {
    final requestId = ++_requestSequence;
    setState(() {
      _isLoading = true;
      _error = null;
      _selectedMarkerRoom = null;
      _selectedRoomId = null;
      _hoveredRoomId = null;
    });

    try {
      final result =
          await ref.read(publicRepositoryProvider).searchRooms(filters);
      if (!mounted || requestId != _requestSequence) return;

      _cardKeys.clear();
      for (final room in result.rooms) {
        _cardKeys[room.id] = GlobalKey();
      }

      setState(() {
        _response = result;
        _isLoading = false;
        _error = null;
      });

      if (_listScrollController.hasClients) {
        _listScrollController.jumpTo(0);
      }

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _fitMapToMarkers();
        }
      });
    } catch (error) {
      if (!mounted || requestId != _requestSequence) return;
      setState(() {
        _isLoading = false;
        _error = error;
      });
    }
  }

  bool _hasValidCoords(RoomSearchResult room) {
    final lat = room.latitude;
    final lng = room.longitude;
    if (lat == null || lng == null) return false;
    return lat.abs() > 0.0001 || lng.abs() > 0.0001;
  }

  List<_NumberedRoomMarker> _buildMarkers() {
    final rawMarkers = _response?.mapMarkers ?? const <RoomSearchResult>[];
    final valid = rawMarkers.where(_hasValidCoords).toList();
    final coordCounts = <String, int>{};
    final result = <_NumberedRoomMarker>[];

    for (int i = 0; i < valid.length; i++) {
      final room = valid[i];
      final baseLat = room.latitude!;
      final baseLng = room.longitude!;
      final coordKey =
          '${baseLat.toStringAsFixed(5)},${baseLng.toStringAsFixed(5)}';
      final occurrence = coordCounts[coordKey] ?? 0;
      coordCounts[coordKey] = occurrence + 1;

      LatLng point;
      if (occurrence == 0) {
        point = LatLng(baseLat, baseLng);
      } else {
        // Deterministic spiral offset so multiple rooms at the same BH
        // remain individually clickable.
        final angle = occurrence * 1.15;
        final radius = 0.00009 * (1 + (occurrence ~/ 6));
        point = LatLng(
          baseLat + math.cos(angle) * radius,
          baseLng + math.sin(angle) * radius,
        );
      }

      result.add(
        _NumberedRoomMarker(
          index: i + 1,
          room: room,
          point: point,
        ),
      );
    }

    return result;
  }

  void _fitMapToMarkers() {
    if (!_mapReady) return;
    final markers = _buildMarkers();
    if (markers.isEmpty) {
      _safeMoveMap(
        const LatLng(AppConfig.defaultLat, AppConfig.defaultLng),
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
          padding: const EdgeInsets.all(48),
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
      // Map not mounted yet.
    }
  }

  void _zoomBy(double delta) {
    if (!_mapReady) return;
    try {
      final currentZoom = _mapController.camera.zoom;
      final target = (currentZoom + delta).clamp(5.0, 19.0);
      _mapController.move(_mapController.camera.center, target);
    } catch (_) {
      // Ignore if map not ready.
    }
  }

  void _focusRoomOnMap(
    RoomSearchResult room, {
    required bool openPopup,
  }) {
    if (!_hasValidCoords(room)) return;
    final markers = _buildMarkers();
    final match = markers.where((m) => m.room.id == room.id).firstOrNull;
    final target = match?.point ?? LatLng(room.latitude!, room.longitude!);

    if (openPopup) {
      setState(() {
        _selectedRoomId = room.id;
        _selectedMarkerRoom = room;
      });
    }

    if (_mapReady) {
      double targetZoom = 15.0;
      try {
        targetZoom = math.max(_mapController.camera.zoom, 14.5);
      } catch (_) {
        targetZoom = 15.0;
      }
      _safeMoveMap(target, targetZoom);
    }
  }

  void _onCardHover(RoomSearchResult room, bool hovering) {
    _hoverPanDebounce?.cancel();
    if (hovering) {
      setState(() => _hoveredRoomId = room.id);
      if (_hasValidCoords(room) && _mapReady) {
        _hoverPanDebounce = Timer(const Duration(milliseconds: 140), () {
          if (mounted && _hoveredRoomId == room.id) {
            _focusRoomOnMap(room, openPopup: false);
          }
        });
      }
    } else if (_hoveredRoomId == room.id) {
      setState(() => _hoveredRoomId = null);
    }
  }

  void _onMarkerTap(_NumberedRoomMarker marker) {
    setState(() {
      _selectedRoomId = marker.room.id;
      _selectedMarkerRoom = marker.room;
    });

    double targetZoom = 15.5;
    if (_mapReady) {
      try {
        targetZoom = math.max(_mapController.camera.zoom, 15.0);
      } catch (_) {
        targetZoom = 15.5;
      }
      _safeMoveMap(marker.point, targetZoom);
    }

    final key = _cardKeys[marker.room.id];
    final cardContext = key?.currentContext;
    if (cardContext != null) {
      Scrollable.ensureVisible(
        cardContext,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        alignment: 0.14,
      );
    }
  }

  void _toggleCityOnly(bool nextValue) {
    final updated = _activeFilters.copyWith(
      cityOnly: nextValue,
      page: 1,
    );
    context.go(buildSearchRoute(updated, fromMap: widget.fromMap));
  }

  void _goToPage(int page) {
    final meta = _response?.meta;
    if (meta == null) return;
    final clamped = page.clamp(1, math.max(1, meta.lastPage)).toInt();
    if (clamped == meta.currentPage) return;
    final updated = _activeFilters.copyWith(page: clamped);
    context.go(buildSearchRoute(updated, fromMap: widget.fromMap));
  }

  Future<void> _contactViaWhatsApp(RoomSearchResult room) async {
    // Log click asynchronously so browser popup blockers do not block WhatsApp.
    unawaited(_logRoomClickNonBlocking(room));

    final message =
        "Hi, I'm interested in Room ${room.roomNumber} at ${room.bhName} from BH FINDER!";
    final url = buildWhatsAppUrl(room.bhContact ?? '', message);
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
              room.bhContact != null && room.bhContact!.trim().isNotEmpty
                  ? 'Could not launch WhatsApp automatically. Contact: ${room.bhContact}'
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
              room.bhContact != null && room.bhContact!.trim().isNotEmpty
                  ? 'Unable to open WhatsApp. Reach out at ${room.bhContact}.'
                  : 'Unable to open WhatsApp right now.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _logRoomClickNonBlocking(RoomSearchResult room) async {
    try {
      await ref
          .read(publicRepositoryProvider)
          .logRoomClick(room.id, _activeFilters);
    } catch (_) {
      // Telemetry failures must never disrupt the seeker experience.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: BrandNavbar(
        currentPath: '/search',
        onNavigate: (route) => context.go(route),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktopSplit = constraints.maxWidth >= 992;
          final markers = _buildMarkers();
          final markerIndexByRoomId = <int, int>{
            for (final m in markers) m.room.id: m.index,
          };

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (widget.fromMap) _buildFromMapBanner(context),
              _buildSummaryHeader(
                context,
                isDesktopSplit: isDesktopSplit,
                markersCount: markers.length,
              ),
              Expanded(
                child: _buildBody(
                  context,
                  isDesktopSplit: isDesktopSplit,
                  markers: markers,
                  markerIndexByRoomId: markerIndexByRoomId,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFromMapBanner(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.infoLight,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppBreakpoints.maxContentWidth,
          ),
          child: Row(
            children: <Widget>[
              const Icon(
                Icons.explore_outlined,
                size: 17,
                color: AppColors.info,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Results filtered from map selection',
                  style: TextStyle(
                    fontFamily: AppTypography.bodyFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.infoDark,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => context.go('/map'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.infoDark,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                ),
                icon: const Icon(Icons.arrow_back_rounded, size: 15),
                label: const Text('Back to Map'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryHeader(
    BuildContext context, {
    required bool isDesktopSplit,
    required int markersCount,
  }) {
    final meta = _response?.meta;
    final total = meta?.total ?? 0;

    final amenityLabels = <String>[
      if (_activeFilters.wifi) 'WiFi',
      if (_activeFilters.ac) 'AC',
      if (_activeFilters.bathroom) 'Bathroom',
      if (_activeFilters.kitchen) 'Kitchen',
      if (_activeFilters.parking) 'Parking',
    ];

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceElevated,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: isDesktopSplit ? 28 : 16,
        vertical: 16,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppBreakpoints.maxContentWidth,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(
                          'Matching Rooms',
                          style: AppTypography.display(
                            isDesktopSplit ? 24 : 21,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                            height: 1.1,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Text(
                            _isLoading
                                ? 'Searching rooms...'
                                : '$total rooms found',
                            style: AppTypography.mono(
                              12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        if (!_isLoading &&
                            meta != null &&
                            meta.total > 0)
                          Text(
                            'Page ${meta.currentPage} of ${math.max(1, meta.lastPage)}',
                            style: AppTypography.mono(
                              11.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        if (!isDesktopSplit)
                          SegmentedButton<bool>(
                            segments: <ButtonSegment<bool>>[
                              const ButtonSegment<bool>(
                                value: false,
                                icon: Icon(Icons.view_list_rounded, size: 17),
                                label: Text('List'),
                              ),
                              ButtonSegment<bool>(
                                value: true,
                                icon: const Icon(Icons.map_outlined, size: 17),
                                label: Text('Map ($markersCount)'),
                              ),
                            ],
                            selected: <bool>{_showMobileMap},
                            onSelectionChanged: (selection) {
                              final nextShowMap = selection.first;
                              setState(() {
                                _showMobileMap = nextShowMap;
                                if (!nextShowMap) {
                                  _mapReady = false;
                                }
                              });
                              if (_showMobileMap) {
                                WidgetsBinding.instance.addPostFrameCallback(
                                  (_) {
                                    if (mounted) _fitMapToMarkers();
                                  },
                                );
                              }
                            },
                            style: const ButtonStyle(
                              visualDensity: VisualDensity.compact,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                        OutlinedButton.icon(
                          onPressed: () => context.go('/'),
                          icon: const Icon(Icons.tune_rounded, size: 16),
                          label: const Text('New Search'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            backgroundColor: AppColors.surface,
                            side: const BorderSide(
                              color: AppColors.borderStrong,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  _FilterSummaryPill(
                    icon: Icons.location_on_outlined,
                    label: _activeFilters.city.isNotEmpty
                        ? _activeFilters.city
                        : 'Any City',
                    accent: true,
                  ),
                  _FilterSummaryPill(
                    icon: Icons.payments_outlined,
                    label: 'Max ${formatPeso(_activeFilters.maxBudget)}/mo',
                    mono: true,
                  ),
                  for (final amenity in amenityLabels)
                    _FilterSummaryPill(
                      icon: Icons.check_rounded,
                      label: amenity,
                    ),
                  FilterChip(
                    label: const Text('City only'),
                    selected: _activeFilters.cityOnly,
                    onSelected: _toggleCityOnly,
                    avatar: Icon(
                      Icons.location_city_rounded,
                      size: 15,
                      color: _activeFilters.cityOnly
                          ? AppColors.primary
                          : AppColors.textMuted,
                    ),
                    backgroundColor: AppColors.surface,
                    selectedColor: AppColors.primaryLight,
                    checkmarkColor: AppColors.primary,
                    labelStyle: TextStyle(
                      fontFamily: AppTypography.bodyFamily,
                      fontSize: 12.5,
                      fontWeight: _activeFilters.cityOnly
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: _activeFilters.cityOnly
                          ? AppColors.primaryDark
                          : AppColors.textSecondary,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    side: BorderSide(
                      color: _activeFilters.cityOnly
                          ? AppColors.primary
                          : AppColors.border,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context, {
    required bool isDesktopSplit,
    required List<_NumberedRoomMarker> markers,
    required Map<int, int> markerIndexByRoomId,
  }) {
    if (_isLoading) {
      return const LoadingView(
        message: 'Finding the best matching boarding house rooms...',
      );
    }

    if (_error != null) {
      return ErrorStateView(
        title: 'Unable to load search results',
        error: _error,
        onRetry: () => _fetchSearchResults(_activeFilters),
      );
    }

    final response = _response;
    if (response == null || response.rooms.isEmpty) {
      return SingleChildScrollView(
        child: EmptyStateView(
          icon: Icons.search_off_rounded,
          title: 'No matching rooms found',
          description: _activeFilters.cityOnly
              ? 'No available rooms matched in ${_activeFilters.city}. Try turning off "City only" or raising your budget.'
              : 'Try increasing your monthly budget, adjusting selected amenities, or exploring all boarding houses on the map.',
          actionLabel: _activeFilters.cityOnly
              ? 'Include Nearby Cities'
              : 'Start a New Search',
          onAction: _activeFilters.cityOnly
              ? () => _toggleCityOnly(false)
              : () => context.go('/'),
        ),
      );
    }

    if (isDesktopSplit) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppBreakpoints.maxContentWidth,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 20, 28, 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: _buildResultsList(
                    context,
                    rooms: response.rooms,
                    meta: response.meta,
                    markerIndexByRoomId: markerIndexByRoomId,
                  ),
                ),
                const SizedBox(width: 24),
                SizedBox(
                  width: 400,
                  child: _buildStickyMapPanel(context, markers: markers),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Mobile / Tablet: Toggleable List or Map
    if (_showMobileMap) {
      return Padding(
        padding: const EdgeInsets.all(14),
        child: _buildStickyMapPanel(context, markers: markers),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: _buildResultsList(
        context,
        rooms: response.rooms,
        meta: response.meta,
        markerIndexByRoomId: markerIndexByRoomId,
        isMobileMode: true,
      ),
    );
  }

  Widget _buildResultsList(
    BuildContext context, {
    required List<RoomSearchResult> rooms,
    required SearchMeta meta,
    required Map<int, int> markerIndexByRoomId,
    bool isMobileMode = false,
  }) {
    return ListView.separated(
      controller: _listScrollController,
      padding: const EdgeInsets.only(bottom: 24, right: 4),
      itemCount: rooms.length + (meta.lastPage > 1 ? 1 : 0),
      separatorBuilder: (context, index) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        if (index >= rooms.length) {
          return _PaginationBar(
            meta: meta,
            onPageSelected: _goToPage,
          );
        }

        final room = rooms[index];
        final isSelected = _selectedRoomId == room.id;
        final isHovered = _hoveredRoomId == room.id;
        final markerNumber = markerIndexByRoomId[room.id];

        return KeyedSubtree(
          key: _cardKeys[room.id],
          child: _RoomSearchCard(
            room: room,
            markerNumber: markerNumber,
            isHighlighted: isSelected || isHovered,
            isSelected: isSelected,
            onHoverChanged: (hovering) => _onCardHover(room, hovering),
            onTap: () => _focusRoomOnMap(room, openPopup: true),
            onLocateOnMap: () {
              if (isMobileMode) {
                setState(() {
                  _showMobileMap = true;
                  _selectedRoomId = room.id;
                  _selectedMarkerRoom = room;
                });
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    _focusRoomOnMap(room, openPopup: true);
                  }
                });
              } else {
                _focusRoomOnMap(room, openPopup: true);
              }
            },
            onContactWhatsApp: () => _contactViaWhatsApp(room),
          ),
        );
      },
    );
  }

  Widget _buildStickyMapPanel(
    BuildContext context, {
    required List<_NumberedRoomMarker> markers,
  }) {
    final initialCenter = markers.isNotEmpty
        ? markers.first.point
        : const LatLng(AppConfig.defaultLat, AppConfig.defaultLng);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Clean Map Header Strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: const BoxDecoration(
              color: AppColors.surfaceElevated,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.pin_drop_outlined,
                  size: 16,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 7),
                Text(
                  'LOCATION MAP',
                  style: AppTypography.eyebrow(
                    color: AppColors.textSecondary,
                    size: 10.5,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.22),
                    ),
                  ),
                  child: Text(
                    markers.isEmpty
                        ? '0 PINS'
                        : '${markers.length} ${markers.length == 1 ? 'PIN' : 'PINS'}',
                    style: AppTypography.mono(
                      10.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const Spacer(),
                InkWell(
                  onTap: _fitMapToMarkers,
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.center_focus_strong_rounded,
                          size: 14,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Fit all',
                          style: AppTypography.mono(
                            11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Map Canvas
          Expanded(
            child: Stack(
              children: <Widget>[
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: initialCenter,
                    initialZoom:
                        markers.length == 1 ? 15.0 : AppConfig.defaultZoom,
                    minZoom: 5.0,
                    maxZoom: 19.0,
                    onMapReady: () {
                      _mapReady = true;
                      _fitMapToMarkers();
                    },
                    onTap: (_, _) {
                      if (_selectedMarkerRoom != null) {
                        setState(() => _selectedMarkerRoom = null);
                      }
                    },
                  ),
                  children: <Widget>[
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.bhfinder.bh_finder_web',
                    ),
                    MarkerLayer(
                      markers: markers.map((item) {
                        final active = _selectedRoomId == item.room.id ||
                            _hoveredRoomId == item.room.id;
                        return Marker(
                          point: item.point,
                          width: active ? 44 : 34,
                          height: active ? 44 : 34,
                          child: GestureDetector(
                            onTap: () => _onMarkerTap(item),
                            child: _ArchitecturalNumberedMarker(
                              number: item.index,
                              active: active,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),

                // Map zoom & fit controls
                Positioned(
                  top: 12,
                  right: 12,
                  child: Column(
                    children: <Widget>[
                      _MapOverlayButton(
                        icon: Icons.add_rounded,
                        tooltip: 'Zoom in',
                        onPressed: () => _zoomBy(1),
                      ),
                      const SizedBox(height: 6),
                      _MapOverlayButton(
                        icon: Icons.remove_rounded,
                        tooltip: 'Zoom out',
                        onPressed: () => _zoomBy(-1),
                      ),
                      const SizedBox(height: 6),
                      _MapOverlayButton(
                        icon: Icons.center_focus_strong_rounded,
                        tooltip: 'Fit all markers',
                        onPressed: _fitMapToMarkers,
                      ),
                    ],
                  ),
                ),

                // Selected marker floating detail overlay card
                if (_selectedMarkerRoom != null)
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: _MarkerPopupCard(
                      room: _selectedMarkerRoom!,
                      onClose: () =>
                          setState(() => _selectedMarkerRoom = null),
                      onContactWhatsApp: () =>
                          _contactViaWhatsApp(_selectedMarkerRoom!),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NumberedRoomMarker {
  const _NumberedRoomMarker({
    required this.index,
    required this.room,
    required this.point,
  });

  final int index;
  final RoomSearchResult room;
  final LatLng point;
}

class _ArchitecturalNumberedMarker extends StatelessWidget {
  const _ArchitecturalNumberedMarker({
    required this.number,
    required this.active,
  });

  final int number;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final bgColor = active ? AppColors.secondary : AppColors.primary;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white,
          width: active ? 3.0 : 2.2,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: (active ? AppColors.secondaryDark : AppColors.darkSurfaceDeep)
                .withValues(alpha: active ? 0.42 : 0.30),
            blurRadius: active ? 14 : 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Text(
        '$number',
        style: AppTypography.mono(
          active ? 13.5 : 12,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _MarkerPopupCard extends StatelessWidget {
  const _MarkerPopupCard({
    required this.room,
    required this.onClose,
    required this.onContactWhatsApp,
  });

  final RoomSearchResult room;
  final VoidCallback onClose;
  final VoidCallback onContactWhatsApp;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderStrong),
        boxShadow: AppShadows.floating,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: RoomPhotoImage(
                  photoUrl: room.photoUrl,
                  width: 62,
                  height: 62,
                  borderRadius: const BorderRadius.all(Radius.circular(8)),
                  placeholderLabel: '',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            room.bhName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.display(
                              15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                              height: 1.15,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: onClose,
                          borderRadius: BorderRadius.circular(999),
                          child: const Padding(
                            padding: EdgeInsets.all(2),
                            child: Icon(
                              Icons.close_rounded,
                              size: 17,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text.rich(
                      TextSpan(
                        children: <InlineSpan>[
                          TextSpan(
                            text: formatPeso(room.price),
                            style: AppTypography.mono(
                              14.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          TextSpan(
                            text: ' /mo  •  Room ${room.roomNumber}',
                            style: AppTypography.mono(
                              11.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${room.address}, ${room.city}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
          const SizedBox(height: 10),
          const Divider(color: AppColors.divider, height: 1),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              MatchScoreBadge(
                matchScore: room.matchScore,
                badgeLevel: room.badgeLevel,
                showLabel: true,
              ),
              const Spacer(),
              GradientButton(
                label: 'WhatsApp',
                icon: Icons.chat_rounded,
                gradient: AppGradients.brandGradient,
                height: 34,
                borderRadius: 9,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                onPressed: onContactWhatsApp,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RoomSearchCard extends StatelessWidget {
  const _RoomSearchCard({
    required this.room,
    required this.markerNumber,
    required this.isHighlighted,
    required this.isSelected,
    required this.onHoverChanged,
    required this.onTap,
    required this.onLocateOnMap,
    required this.onContactWhatsApp,
  });

  final RoomSearchResult room;
  final int? markerNumber;
  final bool isHighlighted;
  final bool isSelected;
  final ValueChanged<bool> onHoverChanged;
  final VoidCallback onTap;
  final VoidCallback onLocateOnMap;
  final VoidCallback onContactWhatsApp;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final breakdownTooltip =
        'Price: ${room.scoreBreakdown.priceScore.round()}% • '
        'Location: ${room.scoreBreakdown.locationScore.round()}% • '
        'Amenities: ${room.scoreBreakdown.amenityScore.round()}%';

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => onHoverChanged(true),
      onExit: (_) => onHoverChanged(false),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 165),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? AppColors.primary
                  : (isHighlighted ? AppColors.borderStrong : AppColors.border),
              width: isSelected ? 1.7 : 1.0,
            ),
            boxShadow: isHighlighted ? AppShadows.cardHover : AppShadows.card,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final narrow = constraints.maxWidth < 580;

              final photoWidget = Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Stack(
                  children: <Widget>[
                    RoomPhotoImage(
                      photoUrl: room.photoUrl,
                      width: narrow ? double.infinity : 206,
                      height: narrow ? 186 : 196,
                      borderRadius: const BorderRadius.all(Radius.circular(9)),
                    ),
                    if (markerNumber != null)
                      Positioned(
                        top: 9,
                        left: 9,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isHighlighted
                                ? AppColors.secondary
                                : AppColors.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: Text(
                            '$markerNumber',
                            style: AppTypography.mono(
                              11.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      bottom: 9,
                      left: 9,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.darkSurface.withValues(alpha: 0.86),
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.14),
                          ),
                        ),
                        child: Text(
                          'ROOM ${room.roomNumber}',
                          style: AppTypography.mono(
                            10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.scaffoldBackground,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );

              final contentWidget = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // Top Header: Property Title + Tier + Price & Match Score
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                Text(
                                  room.bhName,
                                  style: AppTypography.display(
                                    18.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                    height: 1.15,
                                  ),
                                ),
                                TierBadge(
                                  tier: room.tier,
                                  tierLabel: room.tierLabel,
                                  compact: true,
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Row(
                              children: <Widget>[
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 14,
                                  color: AppColors.textMuted,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    '${room.address}, ${room.city}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontSize: 12.8,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          Text.rich(
                            TextSpan(
                              children: <InlineSpan>[
                                TextSpan(
                                  text: formatPeso(room.price),
                                  style: AppTypography.mono(
                                    21,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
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
                          const SizedBox(height: 6),
                          Tooltip(
                            message: breakdownTooltip,
                            child: MatchScoreBadge(
                              matchScore: room.matchScore,
                              badgeLevel: room.badgeLevel,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),
                  const Divider(color: AppColors.divider, height: 1),
                  const SizedBox(height: 12),

                  // Structured Metadata Row: Room #, Capacity, Contact
                  if (narrow)
                    Wrap(
                      spacing: 18,
                      runSpacing: 10,
                      children: <Widget>[
                        _RoomDetailCell(
                          label: 'ROOM #',
                          value: room.roomNumber,
                          icon: Icons.door_front_door_outlined,
                          monoValue: true,
                        ),
                        _RoomDetailCell(
                          label: 'CAPACITY',
                          value:
                              '${room.capacity} ${room.capacity == 1 ? 'person' : 'persons'}',
                          icon: Icons.people_outline_rounded,
                        ),
                        _RoomDetailCell(
                          label: 'CONTACT',
                          value: (room.bhContact != null &&
                                  room.bhContact!.trim().isNotEmpty)
                              ? room.bhContact!.trim()
                              : 'Not listed',
                          icon: Icons.phone_outlined,
                          monoValue: room.bhContact != null &&
                              room.bhContact!.trim().isNotEmpty,
                        ),
                      ],
                    )
                  else
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _RoomDetailCell(
                            label: 'ROOM #',
                            value: room.roomNumber,
                            icon: Icons.door_front_door_outlined,
                            monoValue: true,
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 28,
                          color: AppColors.divider,
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: _RoomDetailCell(
                              label: 'CAPACITY',
                              value:
                                  '${room.capacity} ${room.capacity == 1 ? 'person' : 'persons'}',
                              icon: Icons.people_outline_rounded,
                            ),
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 28,
                          color: AppColors.divider,
                        ),
                        Expanded(
                          flex: 2,
                          child: Padding(
                            padding: const EdgeInsets.only(left: 10),
                            child: _RoomDetailCell(
                              label: 'CONTACT',
                              value: (room.bhContact != null &&
                                      room.bhContact!.trim().isNotEmpty)
                                  ? room.bhContact!.trim()
                                  : 'Not listed',
                              icon: Icons.phone_outlined,
                              monoValue: room.bhContact != null &&
                                  room.bhContact!.trim().isNotEmpty,
                            ),
                          ),
                        ),
                      ],
                    ),

                  const SizedBox(height: 12),
                  const Divider(color: AppColors.divider, height: 1),
                  const SizedBox(height: 12),

                  // Amenities
                  AmenityChipList(
                    hasWifi: room.hasWifi,
                    hasAc: room.hasAc,
                    hasBathroom: room.hasBathroom,
                    hasKitchen: room.hasKitchen,
                    hasParking: room.hasParking,
                    compact: true,
                  ),

                  if (room.description != null &&
                      room.description!.trim().isNotEmpty) ...<Widget>[
                    const SizedBox(height: 10),
                    Text(
                      room.description!.trim(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.48,
                      ),
                    ),
                  ],

                  const SizedBox(height: 14),

                  // Action Row
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        GradientButton(
                          label: 'Contact via WhatsApp',
                          icon: Icons.chat_rounded,
                          gradient: AppGradients.brandGradient,
                          height: 40,
                          borderRadius: 10,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          onPressed: onContactWhatsApp,
                        ),
                        if (room.hasCoordinates &&
                            (room.latitude!.abs() > 0.0001 ||
                                room.longitude!.abs() > 0.0001))
                          OutlinedButton.icon(
                            onPressed: onLocateOnMap,
                            icon: const Icon(
                              Icons.my_location_rounded,
                              size: 15,
                            ),
                            label: const Text('Locate on Map'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              backgroundColor: AppColors.surfaceElevated,
                              side: const BorderSide(color: AppColors.border),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );

              return Padding(
                padding: const EdgeInsets.all(16),
                child: narrow
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          photoWidget,
                          const SizedBox(height: 14),
                          contentWidget,
                        ],
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          photoWidget,
                          const SizedBox(width: 18),
                          Expanded(child: contentWidget),
                        ],
                      ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _RoomDetailCell extends StatelessWidget {
  const _RoomDetailCell({
    required this.label,
    required this.value,
    required this.icon,
    this.monoValue = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool monoValue;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 12.5, color: AppColors.textMuted),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: AppTypography.bodyFamily,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: monoValue
              ? AppTypography.mono(
                  12.8,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                )
              : const TextStyle(
                  fontFamily: AppTypography.bodyFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
        ),
      ],
    );
  }
}

class _FilterSummaryPill extends StatelessWidget {
  const _FilterSummaryPill({
    required this.icon,
    required this.label,
    this.accent = false,
    this.mono = false,
  });

  final IconData icon;
  final String label;
  final bool accent;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: accent ? AppColors.primaryLight : AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: accent
              ? AppColors.primary.withValues(alpha: 0.30)
              : AppColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            icon,
            size: 13.5,
            color: accent ? AppColors.primary : AppColors.textMuted,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: mono
                ? AppTypography.mono(
                    12,
                    fontWeight: FontWeight.w600,
                    color: accent
                        ? AppColors.primaryDark
                        : AppColors.textSecondary,
                  )
                : TextStyle(
                    fontFamily: AppTypography.bodyFamily,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: accent
                        ? AppColors.primaryDark
                        : AppColors.textSecondary,
                  ),
          ),
        ],
      ),
    );
  }
}

class _PaginationBar extends StatelessWidget {
  const _PaginationBar({
    required this.meta,
    required this.onPageSelected,
  });

  final SearchMeta meta;
  final ValueChanged<int> onPageSelected;

  List<int?> _buildPageWindow() {
    final total = meta.lastPage;
    final current = meta.currentPage;
    if (total <= 7) {
      return List<int?>.generate(total, (i) => i + 1);
    }

    final pages = <int?>[1];
    final start = math.max(2, current - 1);
    final end = math.min(total - 1, current + 1);

    if (start > 2) pages.add(null);
    for (int p = start; p <= end; p++) {
      pages.add(p);
    }
    if (end < total - 1) pages.add(null);
    pages.add(total);
    return pages;
  }

  @override
  Widget build(BuildContext context) {
    final pages = _buildPageWindow();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Wrap(
        spacing: 6,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          OutlinedButton.icon(
            onPressed: meta.hasPrevPage
                ? () => onPageSelected(meta.currentPage - 1)
                : null,
            icon: const Icon(Icons.chevron_left_rounded, size: 17),
            label: const Text('Previous'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textPrimary,
              side: const BorderSide(color: AppColors.border),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          for (final item in pages)
            if (item == null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  '…',
                  style: AppTypography.mono(
                    13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                  ),
                ),
              )
            else
              _PageNumberButton(
                page: item,
                active: item == meta.currentPage,
                onTap: () => onPageSelected(item),
              ),
          OutlinedButton.icon(
            onPressed: meta.hasNextPage
                ? () => onPageSelected(meta.currentPage + 1)
                : null,
            icon: const Icon(Icons.chevron_right_rounded, size: 17),
            iconAlignment: IconAlignment.end,
            label: const Text('Next'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textPrimary,
              side: const BorderSide(color: AppColors.border),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PageNumberButton extends StatelessWidget {
  const _PageNumberButton({
    required this.page,
    required this.active,
    required this.onTap,
  });

  final int page;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: Ink(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: active ? AppColors.primary : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active ? AppColors.primaryDark : AppColors.border,
          ),
        ),
        child: InkWell(
          onTap: active ? null : onTap,
          borderRadius: BorderRadius.circular(10),
          child: Center(
            child: Text(
              '$page',
              style: AppTypography.mono(
                13,
                fontWeight: FontWeight.w700,
                color: active ? Colors.white : AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MapOverlayButton extends StatelessWidget {
  const _MapOverlayButton({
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
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.borderStrong),
              boxShadow: AppShadows.card,
            ),
            child: Icon(icon, size: 18, color: AppColors.primary),
          ),
        ),
      ),
    );
  }
}
