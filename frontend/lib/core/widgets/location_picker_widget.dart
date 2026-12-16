import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';
import '../models/map_models.dart';
import '../network/api_client.dart';
import '../network/api_exception.dart';
import '../theme/app_theme.dart';
import '../utils/json_parsers.dart';

/// Interactive `flutter_map` location picker for Boarding House creation and editing.
///
/// Features:
/// - Debounced (500ms, >=3 chars) address search calling `GET /api/geocode/search`
/// - Clickable result dropdown moving the map to zoom 17 and firing [onAddressSelected]
/// - Tap-on-map pin placement & real-time tabular mono coordinate readout
/// - Philippines geographic bounding validation indicator
/// - Full edit-mode hydration via [initialLatitude] and [initialLongitude]
class LocationPickerWidget extends ConsumerStatefulWidget {
  const LocationPickerWidget({
    super.key,
    required this.onLocationChanged,
    this.initialLatitude,
    this.initialLongitude,
    this.onAddressSelected,
    this.height = 360,
    this.initialZoom = 14.0,
    this.searchHint =
        'Search street, barangay, or landmark in the Philippines...',
  });

  final double? initialLatitude;
  final double? initialLongitude;
  final void Function(double latitude, double longitude) onLocationChanged;
  final void Function(GeocodeResult result)? onAddressSelected;
  final double height;
  final double initialZoom;
  final String searchHint;

  @override
  ConsumerState<LocationPickerWidget> createState() =>
      _LocationPickerWidgetState();
}

class _LocationPickerWidgetState extends ConsumerState<LocationPickerWidget> {
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  Timer? _debounce;
  LatLng? _selectedPoint;
  List<GeocodeResult> _searchResults = const <GeocodeResult>[];
  bool _isSearching = false;
  bool _showDropdown = false;
  String? _searchError;
  int _searchRequestCounter = 0;

  @override
  void initState() {
    super.initState();
    if (widget.initialLatitude != null && widget.initialLongitude != null) {
      _selectedPoint = LatLng(
        widget.initialLatitude!,
        widget.initialLongitude!,
      );
    }
  }

  @override
  void didUpdateWidget(covariant LocationPickerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final coordsChanged =
        oldWidget.initialLatitude != widget.initialLatitude ||
        oldWidget.initialLongitude != widget.initialLongitude;
    if (coordsChanged &&
        widget.initialLatitude != null &&
        widget.initialLongitude != null) {
      final updated = LatLng(widget.initialLatitude!, widget.initialLongitude!);
      final differsFromCurrent = _selectedPoint == null ||
          (_selectedPoint!.latitude - updated.latitude).abs() > 1e-7 ||
          (_selectedPoint!.longitude - updated.longitude).abs() > 1e-7;
      if (differsFromCurrent) {
        setState(() {
          _selectedPoint = updated;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _safeMoveMap(updated, 16.0);
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _safeMoveMap(LatLng center, double zoom) {
    try {
      _mapController.move(center, zoom);
    } catch (_) {
      // MapController may not yet be attached on initial layout frame.
    }
  }

  void _onSearchQueryChanged(String value) {
    _debounce?.cancel();
    final query = value.trim();

    if (query.length < 3) {
      setState(() {
        _isSearching = false;
        _searchResults = const <GeocodeResult>[];
        _showDropdown = false;
        _searchError = null;
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _searchError = null;
    });

    _debounce = Timer(const Duration(milliseconds: 500), () {
      _performGeocodeSearch(query);
    });
  }

  Future<void> _performGeocodeSearch(String query) async {
    final requestId = ++_searchRequestCounter;
    try {
      final data = await ref.read(apiClientProvider).get(
        '/geocode/search',
        queryParameters: <String, dynamic>{
          'q': query,
          'countrycodes': 'ph',
          'limit': 5,
        },
      );

      if (!mounted || requestId != _searchRequestCounter) return;

      final map = parseJsonMap(data);
      final rawResults = parseJsonList(
        map.containsKey('results') ? map['results'] : data,
      );
      final parsed = rawResults
          .map((e) => GeocodeResult.fromJson(parseJsonMap(e)))
          .where((r) => r.displayName.isNotEmpty)
          .toList();

      setState(() {
        _isSearching = false;
        _searchResults = parsed;
        _showDropdown = true;
        _searchError = parsed.isEmpty
            ? 'No matching Philippine addresses found. Try tapping directly on the map.'
            : null;
      });
    } on ApiException catch (error) {
      if (!mounted || requestId != _searchRequestCounter) return;
      setState(() {
        _isSearching = false;
        _searchResults = const <GeocodeResult>[];
        _showDropdown = true;
        _searchError = error.message;
      });
    } catch (_) {
      if (!mounted || requestId != _searchRequestCounter) return;
      setState(() {
        _isSearching = false;
        _searchResults = const <GeocodeResult>[];
        _showDropdown = true;
        _searchError =
            'Address search failed. You can still tap the map to pin.';
      });
    }
  }

  void _selectGeocodeResult(GeocodeResult result) {
    final point = LatLng(result.lat, result.lon);
    setState(() {
      _selectedPoint = point;
      _showDropdown = false;
      _searchError = null;
      _searchController.text = result.displayName;
    });
    _searchFocusNode.unfocus();
    _safeMoveMap(point, 17.0);
    widget.onLocationChanged(point.latitude, point.longitude);
    widget.onAddressSelected?.call(result);
  }

  void _onMapTapped(TapPosition tapPosition, LatLng point) {
    setState(() {
      _selectedPoint = point;
      _showDropdown = false;
    });
    widget.onLocationChanged(point.latitude, point.longitude);
  }

  void _zoomBy(double delta) {
    try {
      final currentZoom = _mapController.camera.zoom;
      final targetZoom = (currentZoom + delta).clamp(5.0, 19.0);
      _mapController.move(_mapController.camera.center, targetZoom);
    } catch (_) {
      // Ignore if map not mounted yet.
    }
  }

  void _resetToDefaultCenter() {
    const fallback = LatLng(AppConfig.defaultLat, AppConfig.defaultLng);
    _safeMoveMap(fallback, AppConfig.defaultZoom);
  }

  @override
  Widget build(BuildContext context) {
    final initialCenter = _selectedPoint ??
        const LatLng(AppConfig.defaultLat, AppConfig.defaultLng);
    final initialZoom = _selectedPoint != null
        ? (widget.initialZoom < 15.0 ? 16.0 : widget.initialZoom)
        : AppConfig.defaultZoom;

    final hasPoint = _selectedPoint != null;
    final inPhilippines = hasPoint &&
        AppConfig.isWithinPhilippines(
          _selectedPoint!.latitude,
          _selectedPoint!.longitude,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Debounced Nominatim geocode search bar
        TextField(
          controller: _searchController,
          focusNode: _searchFocusNode,
          maxLength: 200,
          onChanged: _onSearchQueryChanged,
          decoration: InputDecoration(
            hintText: widget.searchHint,
            counterText: '',
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: AppColors.primary,
            ),
            suffixIcon: _isSearching
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    ),
                  )
                : (_searchController.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          _debounce?.cancel();
                          _searchController.clear();
                          setState(() {
                            _searchResults = const <GeocodeResult>[];
                            _showDropdown = false;
                            _searchError = null;
                            _isSearching = false;
                          });
                        },
                      )
                    : null),
          ),
        ),

        // Geocode search results dropdown
        if (_showDropdown)
          Container(
            margin: const EdgeInsets.only(top: 6),
            constraints: const BoxConstraints(maxHeight: 220),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderStrong),
              boxShadow: AppShadows.floating,
            ),
            child: _searchError != null && _searchResults.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: <Widget>[
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 18,
                          color: AppColors.warningDark,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _searchError!,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    itemCount: _searchResults.length,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final item = _searchResults[index];
                      return ListTile(
                        dense: true,
                        leading: const Icon(
                          Icons.location_on_rounded,
                          color: AppColors.secondary,
                          size: 19,
                        ),
                        title: Text(
                          item.displayName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          '${item.lat.toStringAsFixed(6)}, ${item.lon.toStringAsFixed(6)}'
                          '${item.type != null ? ' • ${item.type}' : ''}',
                          style: AppTypography.mono(
                            11,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                          ),
                        ),
                        onTap: () => _selectGeocodeResult(item),
                      );
                    },
                  ),
          ),

        const SizedBox(height: 10),

        // Interactive hairline-framed flutter_map canvas
        Container(
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadows.card,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: Stack(
              children: <Widget>[
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: initialCenter,
                    initialZoom: initialZoom,
                    minZoom: 5.0,
                    maxZoom: 19.0,
                    onTap: _onMapTapped,
                  ),
                  children: <Widget>[
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.bhfinder.bh_finder_web',
                    ),
                    if (_selectedPoint != null)
                      MarkerLayer(
                        markers: <Marker>[
                          Marker(
                            point: _selectedPoint!,
                            width: 48,
                            height: 52,
                            alignment: Alignment.topCenter,
                            child: const _MapPinMarker(),
                          ),
                        ],
                      ),
                  ],
                ),

                // Top architectural instruction pill
                Positioned(
                  top: 12,
                  left: 12,
                  right: 12,
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6.5,
                      ),
                      decoration: BoxDecoration(
                        color:
                            AppColors.surfaceElevated.withValues(alpha: 0.96),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: AppColors.border),
                        boxShadow: AppShadows.card,
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.touch_app_rounded,
                            size: 14.5,
                            color: AppColors.secondary,
                          ),
                          SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Click anywhere on the map to place pin',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Map zoom & center controls
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: Column(
                    children: <Widget>[
                      _MapControlButton(
                        icon: Icons.add_rounded,
                        tooltip: 'Zoom in',
                        onPressed: () => _zoomBy(1),
                      ),
                      const SizedBox(height: 6),
                      _MapControlButton(
                        icon: Icons.remove_rounded,
                        tooltip: 'Zoom out',
                        onPressed: () => _zoomBy(-1),
                      ),
                      const SizedBox(height: 6),
                      _MapControlButton(
                        icon: Icons.my_location_rounded,
                        tooltip: 'Center on Tandag City',
                        onPressed: _resetToDefaultCenter,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 10),

        // Coordinate & Philippines validation readout bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: !hasPoint
                ? AppColors.surfaceMuted
                : (inPhilippines
                    ? AppColors.successLight
                    : AppColors.warningLight),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: !hasPoint
                  ? AppColors.border
                  : (inPhilippines
                      ? AppColors.success.withValues(alpha: 0.30)
                      : AppColors.warning.withValues(alpha: 0.38)),
            ),
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    !hasPoint
                        ? Icons.location_searching_rounded
                        : (inPhilippines
                            ? Icons.check_circle_rounded
                            : Icons.warning_amber_rounded),
                    size: 17,
                    color: !hasPoint
                        ? AppColors.textMuted
                        : (inPhilippines
                            ? AppColors.successDark
                            : AppColors.warningDark),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      !hasPoint
                          ? 'No pin selected yet'
                          : (inPhilippines
                              ? 'Valid Philippines coordinates'
                              : 'Coordinates appear outside Philippines bounds'),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: !hasPoint
                            ? AppColors.textSecondary
                            : (inPhilippines
                                ? AppColors.successDark
                                : AppColors.warningDark),
                      ),
                    ),
                  ),
                ],
              ),
              if (hasPoint)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    'Lat: ${_selectedPoint!.latitude.toStringAsFixed(6)}   •   '
                    'Lng: ${_selectedPoint!.longitude.toStringAsFixed(6)}',
                    style: AppTypography.mono(
                      12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MapPinMarker extends StatelessWidget {
  const _MapPinMarker();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x40091819),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(
            Icons.home_rounded,
            size: 17,
            color: AppColors.scaffoldBackground,
          ),
        ),
        Container(
          width: 3,
          height: 8,
          decoration: BoxDecoration(
            color: AppColors.secondary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Container(
          width: 7,
          height: 4,
          decoration: BoxDecoration(
            color: AppColors.secondary.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(99),
          ),
        ),
      ],
    );
  }
}

class _MapControlButton extends StatelessWidget {
  const _MapControlButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(10),
          child: Tooltip(
            message: tooltip,
            child: SizedBox(
              width: 36,
              height: 36,
              child: Icon(icon, size: 18.5, color: AppColors.primary),
            ),
          ),
        ),
      ),
    );
  }
}
