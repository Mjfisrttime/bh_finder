import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/models/models.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/widgets.dart';
import 'admin_repository.dart';

/// Dual-mode Admin rooms management screen:
/// - Per-Boarding-House mode when [boardingHouseId] is provided (`/admin/boarding-houses/:bhId/rooms`)
/// - Global All-Rooms mode when [boardingHouseId] is null (`/admin/rooms`)
class AdminRoomsListScreen extends ConsumerStatefulWidget {
  const AdminRoomsListScreen({
    super.key,
    this.boardingHouseId,
  });

  final int? boardingHouseId;

  bool get isPerPropertyMode => boardingHouseId != null;

  @override
  ConsumerState<AdminRoomsListScreen> createState() =>
      _AdminRoomsListScreenState();
}

class _AdminRoomsListScreenState extends ConsumerState<AdminRoomsListScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  BoardingHouseModel? _boardingHouse;
  List<RoomModel> _rooms = const <RoomModel>[];
  final Set<String> _discoveredCities = <String>{...AppConfig.knownCities};

  String _searchQuery = '';
  String? _selectedCity;
  String _selectedStatus = 'all'; // all | available | occupied

  bool _isLoading = true;
  bool _isDeleting = false;
  int? _deletingRoomId;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _loadRooms();
  }

  @override
  void didUpdateWidget(covariant AdminRoomsListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.boardingHouseId != widget.boardingHouseId) {
      _searchDebounce?.cancel();
      _searchController.clear();
      _searchQuery = '';
      _selectedCity = null;
      _selectedStatus = 'all';
      _boardingHouse = null;
      _loadRooms();
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadRooms() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final repo = ref.read(adminRepositoryProvider);
      if (widget.isPerPropertyMode) {
        final result = await repo.getBoardingHouseRooms(
          widget.boardingHouseId!,
        );
        if (!mounted) return;
        setState(() {
          _boardingHouse = result.boardingHouse;
          _rooms = result.rooms;
          _isLoading = false;
        });
      } else {
        final rooms = await repo.getAllRooms(
          city: _selectedCity,
          status: _selectedStatus == 'all' ? null : _selectedStatus,
          search: _searchQuery,
        );
        if (!mounted) return;
        setState(() {
          _boardingHouse = null;
          _rooms = rooms;
          for (final r in rooms) {
            if (r.bhCity != null && r.bhCity!.trim().isNotEmpty) {
              _discoveredCities.add(r.bhCity!.trim());
            }
          }
          _isLoading = false;
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String value) {
    if (widget.isPerPropertyMode) {
      setState(() => _searchQuery = value.trim());
      return;
    }

    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      final trimmed = value.trim();
      if (trimmed != _searchQuery) {
        setState(() => _searchQuery = trimmed);
        _loadRooms();
      }
    });
  }

  List<RoomModel> get _visibleRooms {
    if (!widget.isPerPropertyMode) return _rooms;
    return _rooms.where((room) {
      if (_selectedStatus != 'all' &&
          room.status.trim().toLowerCase() != _selectedStatus) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchesNumber = room.roomNumber.toLowerCase().contains(q);
        final matchesDesc =
            (room.description ?? '').toLowerCase().contains(q);
        if (!matchesNumber && !matchesDesc) return false;
      }
      return true;
    }).toList();
  }

  bool get _hasActiveFilters =>
      _searchQuery.isNotEmpty ||
      (_selectedCity != null && _selectedCity!.isNotEmpty) ||
      _selectedStatus != 'all';

  void _clearFilters() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _selectedCity = null;
      _selectedStatus = 'all';
    });
    if (!widget.isPerPropertyMode) {
      _loadRooms();
    }
  }

  Future<void> _confirmAndDeleteRoom(RoomModel room) async {
    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: 'Delete Room ${room.roomNumber}?',
      message:
          'Are you sure you want to permanently delete Room ${room.roomNumber}'
          '${room.bhName != null ? ' from ${room.bhName}' : ''}? '
          'Its uploaded photo and tier classification will also be removed.',
      confirmLabel: 'Delete Room',
    );

    if (!confirmed || !mounted) return;

    setState(() {
      _isDeleting = true;
      _deletingRoomId = room.id;
    });

    try {
      await ref.read(adminRepositoryProvider).deleteRoom(room.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Deleted Room ${room.roomNumber}.'),
          backgroundColor: AppColors.successDark,
        ),
      );
      setState(() {
        _isDeleting = false;
        _deletingRoomId = null;
      });
      await _loadRooms();
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isDeleting = false;
        _deletingRoomId = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.detailedMessage),
          backgroundColor: AppColors.dangerDark,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isDeleting = false;
        _deletingRoomId = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete room: $error'),
          backgroundColor: AppColors.dangerDark,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final mobile = isMobile(context);
    final rooms = _visibleRooms;
    final sortedCities = _discoveredCities.toList()..sort();

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _loadRooms,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(
          horizontal: mobile ? 16 : 28,
          vertical: 24,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppBreakpoints.maxContentWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // Top Header (Per-Property or Global Mode)
                if (widget.isPerPropertyMode)
                  _buildPerPropertyHeader(context)
                else
                  _buildGlobalHeader(context, rooms.length),

                const SizedBox(height: 18),

                // Filter Toolbar
                _buildFilterCard(context, sortedCities),

                const SizedBox(height: 20),

                // Rooms Content
                if (_isLoading)
                  const _RoomsSurfaceBox(
                    child: LoadingView(message: 'Loading rooms...'),
                  )
                else if (_error != null)
                  _RoomsSurfaceBox(
                    child: ErrorStateView(
                      title: 'Unable to load rooms',
                      error: _error,
                      onRetry: _loadRooms,
                    ),
                  )
                else if (rooms.isEmpty)
                  _RoomsSurfaceBox(
                    child: EmptyStateView(
                      icon: Icons.meeting_room_outlined,
                      title: _hasActiveFilters
                          ? 'No matching rooms found'
                          : 'No rooms listed yet',
                      description: _hasActiveFilters
                          ? 'Try clearing or adjusting your active search and status filters.'
                          : (widget.isPerPropertyMode
                              ? 'Add the first room for this boarding house to publish it to seekers.'
                              : 'Rooms created under any boarding house will appear here.'),
                      actionLabel: _hasActiveFilters
                          ? 'Clear Filters'
                          : (widget.isPerPropertyMode
                              ? 'Add Room'
                              : 'View Boarding Houses'),
                      onAction: _hasActiveFilters
                          ? _clearFilters
                          : () {
                              if (widget.isPerPropertyMode) {
                                context.go(
                                  '/admin/boarding-houses/${widget.boardingHouseId}/rooms/new',
                                );
                              } else {
                                context.go('/admin/boarding-houses');
                              }
                            },
                    ),
                  )
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth >= 960) {
                        return _DesktopRoomsTable(
                          rooms: rooms,
                          showBoardingHouseColumn: !widget.isPerPropertyMode,
                          isDeleting: _isDeleting,
                          deletingRoomId: _deletingRoomId,
                          onOpenBoardingHouse: (bhId) =>
                              context.go('/admin/boarding-houses/$bhId/rooms'),
                          onEdit: (room) =>
                              context.go('/admin/rooms/${room.id}/edit'),
                          onDelete: _confirmAndDeleteRoom,
                        );
                      }
                      return _MobileRoomsList(
                        rooms: rooms,
                        showBoardingHouse: !widget.isPerPropertyMode,
                        isDeleting: _isDeleting,
                        deletingRoomId: _deletingRoomId,
                        onOpenBoardingHouse: (bhId) =>
                            context.go('/admin/boarding-houses/$bhId/rooms'),
                        onEdit: (room) =>
                            context.go('/admin/rooms/${room.id}/edit'),
                        onDelete: _confirmAndDeleteRoom,
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPerPropertyHeader(BuildContext context) {
    final bh = _boardingHouse;
    final availableCount = _rooms.where((r) => r.isAvailable).length;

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
          Container(height: 3, color: AppColors.primary),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    OutlinedButton.icon(
                      onPressed: () => context.go('/admin/boarding-houses'),
                      icon: const Icon(Icons.arrow_back_rounded, size: 17),
                      label: const Text('Back to Boarding Houses'),
                    ),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        OutlinedButton.icon(
                          onPressed: () => context.go(
                            '/admin/boarding-houses/${widget.boardingHouseId}/edit',
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 17),
                          label: const Text('Edit Property'),
                        ),
                        GradientButton(
                          label: 'Add Room',
                          icon: Icons.add_rounded,
                          onPressed: () => context.go(
                            '/admin/boarding-houses/${widget.boardingHouseId}/rooms/new',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 16,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'PROPERTY INVENTORY',
                          style: AppTypography.eyebrow(),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          bh?.name ??
                              'Boarding House #${widget.boardingHouseId}',
                          style: AppTypography.display(
                            22,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (bh != null) ...<Widget>[
                          const SizedBox(height: 4),
                          Text(
                            '${bh.address}${bh.barangay != null && bh.barangay!.isNotEmpty ? ', Brgy. ${bh.barangay}' : ''} • ${bh.city}',
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 13.3,
                            ),
                          ),
                        ],
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        if (bh != null)
                          _SummaryTag(
                            icon: Icons.location_city_rounded,
                            label: bh.city,
                            color: AppColors.primary,
                            bg: AppColors.primaryLight,
                          ),
                        _SummaryTag(
                          icon: Icons.meeting_room_outlined,
                          label: '${_rooms.length} Total',
                          color: AppColors.textPrimary,
                          bg: AppColors.surfaceMuted,
                          mono: true,
                        ),
                        _SummaryTag(
                          icon: Icons.check_circle_outline_rounded,
                          label: '$availableCount Available',
                          color: AppColors.successDark,
                          bg: AppColors.successLight,
                          mono: true,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlobalHeader(BuildContext context, int count) {
    final mobile = isMobile(context);

    return Wrap(
      spacing: 16,
      runSpacing: 12,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: <Widget>[
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'PLATFORM ROOM INVENTORY',
              style: AppTypography.eyebrow(),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  'All Rooms',
                  style: AppTypography.display(
                    mobile ? 22 : 25,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4.5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.24),
                    ),
                  ),
                  child: Text(
                    '$count ${count == 1 ? 'Room' : 'Rooms'}',
                    style: AppTypography.mono(
                      12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: <Widget>[
            OutlinedButton.icon(
              onPressed: _isLoading ? null : _loadRooms,
              icon: const Icon(Icons.refresh_rounded, size: 17),
              label: const Text('Refresh'),
            ),
            OutlinedButton.icon(
              onPressed: () => context.go('/admin/boarding-houses'),
              icon: const Icon(Icons.home_work_outlined, size: 17),
              label: const Text('Browse Properties'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFilterCard(BuildContext context, List<String> sortedCities) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 820;

          final searchField = TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            decoration: InputDecoration(
              hintText: widget.isPerPropertyMode
                  ? 'Filter by room number or description...'
                  : 'Search room #, boarding house name, or description...',
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 19,
                color: AppColors.textMuted,
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () {
                        _searchDebounce?.cancel();
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                        if (!widget.isPerPropertyMode) {
                          _loadRooms();
                        }
                      },
                    )
                  : null,
            ),
          );

          final cityDropdown = DropdownButtonFormField<String?>(
            key: ValueKey<String?>('rooms_city_$_selectedCity'),
            initialValue: _selectedCity,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'City',
              prefixIcon: Icon(
                Icons.location_city_rounded,
                size: 19,
                color: AppColors.textMuted,
              ),
            ),
            items: <DropdownMenuItem<String?>>[
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('All Cities'),
              ),
              ...sortedCities.map(
                (city) => DropdownMenuItem<String?>(
                  value: city,
                  child: Text(city, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
            onChanged: (value) {
              setState(() => _selectedCity = value);
              _loadRooms();
            },
          );

          final statusDropdown = DropdownButtonFormField<String>(
            key: ValueKey<String>('rooms_status_$_selectedStatus'),
            initialValue: _selectedStatus,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Status',
              prefixIcon: Icon(
                Icons.toggle_on_outlined,
                size: 20,
                color: AppColors.textMuted,
              ),
            ),
            items: const <DropdownMenuItem<String>>[
              DropdownMenuItem<String>(
                value: 'all',
                child: Text('All Statuses'),
              ),
              DropdownMenuItem<String>(
                value: 'available',
                child: Text('Available'),
              ),
              DropdownMenuItem<String>(
                value: 'occupied',
                child: Text('Occupied'),
              ),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() => _selectedStatus = value);
              if (!widget.isPerPropertyMode) {
                _loadRooms();
              }
            },
          );

          if (wide) {
            return Row(
              children: <Widget>[
                Expanded(flex: 5, child: searchField),
                if (!widget.isPerPropertyMode) ...<Widget>[
                  const SizedBox(width: 12),
                  Expanded(flex: 3, child: cityDropdown),
                ],
                const SizedBox(width: 12),
                Expanded(flex: 3, child: statusDropdown),
                if (_hasActiveFilters) ...<Widget>[
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: _clearFilters,
                    icon: const Icon(Icons.filter_alt_off_rounded, size: 16),
                    label: const Text('Clear Filters'),
                  ),
                ],
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              searchField,
              if (!widget.isPerPropertyMode) ...<Widget>[
                const SizedBox(height: 12),
                cityDropdown,
              ],
              const SizedBox(height: 12),
              statusDropdown,
              if (_hasActiveFilters) ...<Widget>[
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton.icon(
                    onPressed: _clearFilters,
                    icon: const Icon(Icons.filter_alt_off_rounded, size: 16),
                    label: const Text('Clear Filters'),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _RoomsSurfaceBox extends StatelessWidget {
  const _RoomsSurfaceBox({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: child,
    );
  }
}

class _DesktopRoomsTable extends StatelessWidget {
  const _DesktopRoomsTable({
    required this.rooms,
    required this.showBoardingHouseColumn,
    required this.isDeleting,
    required this.deletingRoomId,
    required this.onOpenBoardingHouse,
    required this.onEdit,
    required this.onDelete,
  });

  final List<RoomModel> rooms;
  final bool showBoardingHouseColumn;
  final bool isDeleting;
  final int? deletingRoomId;
  final ValueChanged<int> onOpenBoardingHouse;
  final ValueChanged<RoomModel> onEdit;
  final ValueChanged<RoomModel> onDelete;

  static const TextStyle _colHeaderStyle = TextStyle(
    fontFamily: AppTypography.bodyFamily,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.9,
    color: AppColors.textSecondary,
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 1040),
          child: DataTable(
            headingRowColor:
                const WidgetStatePropertyAll<Color>(AppColors.surfaceMuted),
            headingRowHeight: 46,
            dataRowMinHeight: 76,
            dataRowMaxHeight: 96,
            columnSpacing: 18,
            horizontalMargin: 18,
            dividerThickness: 1,
            columns: <DataColumn>[
              const DataColumn(label: Text('ROOM', style: _colHeaderStyle)),
              if (showBoardingHouseColumn)
                const DataColumn(
                  label: Text('PROPERTY', style: _colHeaderStyle),
                ),
              const DataColumn(label: Text('RATE', style: _colHeaderStyle)),
              const DataColumn(label: Text('CAPACITY', style: _colHeaderStyle)),
              const DataColumn(
                label: Text('STATUS & TIER', style: _colHeaderStyle),
              ),
              const DataColumn(
                label: Text('AMENITIES', style: _colHeaderStyle),
              ),
              const DataColumn(label: Text('ACTIONS', style: _colHeaderStyle)),
            ],
            rows: rooms.map((room) {
              final deletingThis = isDeleting && deletingRoomId == room.id;

              return DataRow(
                cells: <DataCell>[
                  // Photo thumbnail + Mono Room #
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: RoomPhotoImage(
                            photoUrl: room.resolvedPhotoUrl,
                            width: 64,
                            height: 48,
                            borderRadius: BorderRadius.circular(8),
                            placeholderLabel: '',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Room ${room.roomNumber}',
                              style: AppTypography.mono(
                                13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'ID #${room.id}',
                              style: AppTypography.mono(
                                11,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Clickable Property Pill (global mode)
                  if (showBoardingHouseColumn)
                    DataCell(
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 205),
                        child: _ClickablePropertyPill(
                          name: room.bhName ?? 'Property #${room.bhId}',
                          city: room.bhCity,
                          onTap: () => onOpenBoardingHouse(room.bhId),
                        ),
                      ),
                    ),

                  // Mono Price /mo
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: <Widget>[
                        Text(
                          formatPeso(room.price),
                          style: AppTypography.mono(
                            14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 3),
                        const Text(
                          '/mo',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Mono Capacity
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.people_outline_rounded,
                          size: 15,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${room.capacity} ${room.capacity == 1 ? 'person' : 'persons'}',
                          style: AppTypography.mono(
                            12.2,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Status & Tier badges
                  DataCell(
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        RoomStatusBadge(status: room.status, compact: true),
                        const SizedBox(height: 5),
                        TierBadge(
                          tier: room.tier,
                          tierLabel: room.tierLabel,
                          compact: true,
                        ),
                      ],
                    ),
                  ),

                  // Amenities
                  DataCell(
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 245),
                      child: AmenityChipList(
                        hasWifi: room.hasWifi,
                        hasAc: room.hasAc,
                        hasBathroom: room.hasBathroom,
                        hasKitchen: room.hasKitchen,
                        hasParking: room.hasParking,
                        compact: true,
                      ),
                    ),
                  ),

                  // Actions
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        OutlinedButton.icon(
                          onPressed: deletingThis ? null : () => onEdit(room),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 7,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 15),
                          label: const Text(
                            'Edit',
                            style: TextStyle(fontSize: 12.5),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          tooltip: 'Delete room',
                          onPressed: deletingThis ? null : () => onDelete(room),
                          style: IconButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: BorderSide(
                                color: AppColors.danger.withValues(alpha: 0.28),
                              ),
                            ),
                            padding: const EdgeInsets.all(7),
                            minimumSize: const Size(34, 34),
                          ),
                          icon: deletingThis
                              ? const SizedBox(
                                  width: 15,
                                  height: 15,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.danger,
                                  ),
                                )
                              : const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 17,
                                  color: AppColors.danger,
                                ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

class _ClickablePropertyPill extends StatelessWidget {
  const _ClickablePropertyPill({
    required this.name,
    required this.city,
    required this.onTap,
  });

  final String name;
  final String? city;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primaryLight,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.22),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                Icons.home_work_outlined,
                size: 14,
                color: AppColors.primary,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.2,
                        color: AppColors.primary,
                      ),
                    ),
                    if (city != null && city!.isNotEmpty)
                      Text(
                        city!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.8,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileRoomsList extends StatelessWidget {
  const _MobileRoomsList({
    required this.rooms,
    required this.showBoardingHouse,
    required this.isDeleting,
    required this.deletingRoomId,
    required this.onOpenBoardingHouse,
    required this.onEdit,
    required this.onDelete,
  });

  final List<RoomModel> rooms;
  final bool showBoardingHouse;
  final bool isDeleting;
  final int? deletingRoomId;
  final ValueChanged<int> onOpenBoardingHouse;
  final ValueChanged<RoomModel> onEdit;
  final ValueChanged<RoomModel> onDelete;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: rooms.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final room = rooms[index];
        final deletingThis = isDeleting && deletingRoomId == room.id;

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
              RoomPhotoImage(
                photoUrl: room.resolvedPhotoUrl,
                height: 165,
                borderRadius: BorderRadius.zero,
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Room ${room.roomNumber}',
                                style: AppTypography.mono(
                                  16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              if (showBoardingHouse) ...<Widget>[
                                const SizedBox(height: 6),
                                _ClickablePropertyPill(
                                  name: room.bhName ?? 'Property #${room.bhId}',
                                  city: room.bhCity,
                                  onTap: () => onOpenBoardingHouse(room.bhId),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: <Widget>[
                            Text(
                              formatPeso(room.price),
                              style: AppTypography.mono(
                                17,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            const Text(
                              '/mo',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        RoomStatusBadge(status: room.status, compact: true),
                        TierBadge(
                          tier: room.tier,
                          tierLabel: room.tierLabel,
                          compact: true,
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3.5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMuted,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            'Cap: ${room.capacity}',
                            style: AppTypography.mono(
                              11.2,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    AmenityChipList(
                      hasWifi: room.hasWifi,
                      hasAc: room.hasAc,
                      hasBathroom: room.hasBathroom,
                      hasKitchen: room.hasKitchen,
                      hasParking: room.hasParking,
                      compact: true,
                    ),
                    const SizedBox(height: 14),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: deletingThis ? null : () => onEdit(room),
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            label: const Text('Edit Room'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton.icon(
                          onPressed: deletingThis ? null : () => onDelete(room),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.dangerDark,
                            side: BorderSide(
                              color: AppColors.danger.withValues(alpha: 0.4),
                            ),
                          ),
                          icon: deletingThis
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.danger,
                                  ),
                                )
                              : const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 16,
                                ),
                          label: const Text('Delete'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SummaryTag extends StatelessWidget {
  const _SummaryTag({
    required this.icon,
    required this.label,
    required this.color,
    required this.bg,
    this.mono = false,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color bg;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: mono
                ? AppTypography.mono(
                    11.8,
                    fontWeight: FontWeight.w700,
                    color: color,
                  )
                : TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
          ),
        ],
      ),
    );
  }
}
