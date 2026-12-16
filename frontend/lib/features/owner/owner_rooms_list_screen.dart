import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/models.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/widgets.dart';
import 'owner_repository.dart';

/// Displays all rooms for a specific boarding house with 16:10 photo framing,
/// status/tier badges, tabular monthly rent readouts, amenity chips, and Edit/Delete actions.
class OwnerRoomsListScreen extends ConsumerStatefulWidget {
  const OwnerRoomsListScreen({super.key, required this.boardingHouseId});

  final int boardingHouseId;

  @override
  ConsumerState<OwnerRoomsListScreen> createState() =>
      _OwnerRoomsListScreenState();
}

class _OwnerRoomsListScreenState extends ConsumerState<OwnerRoomsListScreen> {
  BoardingHouseModel? _boardingHouse;
  List<RoomModel> _rooms = const <RoomModel>[];
  String _statusFilter = 'all'; // all | available | occupied
  bool _isLoading = true;
  bool _isRefreshing = false;
  int? _deletingRoomId;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _loadRooms();
  }

  @override
  void didUpdateWidget(covariant OwnerRoomsListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.boardingHouseId != widget.boardingHouseId) {
      _loadRooms();
    }
  }

  Future<void> _loadRooms({bool refresh = false}) async {
    if (!mounted) return;
    setState(() {
      if (refresh) {
        _isRefreshing = true;
      } else {
        _isLoading = true;
      }
      _error = null;
    });

    try {
      final result = await ref
          .read(ownerRepositoryProvider)
          .getRooms(widget.boardingHouseId);
      if (!mounted) return;
      setState(() {
        _boardingHouse = result.boardingHouse;
        _rooms = result.rooms;
        _isLoading = false;
        _isRefreshing = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _isLoading = false;
        _isRefreshing = false;
      });
    }
  }

  Future<void> _confirmAndDeleteRoom(RoomModel room) async {
    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: 'Delete Room #${room.roomNumber}',
      message:
          'Are you sure you want to delete Room #${room.roomNumber}? Its room photo and pricing classification will also be removed.',
      confirmLabel: 'Delete Room',
    );
    if (!confirmed || !mounted) return;

    setState(() => _deletingRoomId = room.id);
    try {
      await ref.read(ownerRepositoryProvider).deleteRoom(room.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.successDark,
          content: Text('Deleted Room #${room.roomNumber} successfully.'),
        ),
      );
      await _loadRooms(refresh: true);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.dangerDark,
          content: Text(error.message),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.dangerDark,
          content: Text('Failed to delete room: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _deletingRoomId = null);
      }
    }
  }

  List<RoomModel> get _filteredRooms {
    if (_statusFilter == 'available') {
      return _rooms.where((r) => r.isAvailable).toList();
    }
    if (_statusFilter == 'occupied') {
      return _rooms.where((r) => !r.isAvailable).toList();
    }
    return _rooms;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _boardingHouse == null) {
      return const LoadingView(message: 'Loading boarding house rooms...');
    }

    if (_error != null && _boardingHouse == null) {
      return ErrorStateView(
        title: 'Unable to load rooms',
        error: _error,
        onRetry: _loadRooms,
      );
    }

    final bh = _boardingHouse!;
    final availableCount = _rooms.where((r) => r.isAvailable).length;
    final occupiedCount = _rooms.length - availableCount;
    final visibleRooms = _filteredRooms;
    final compact = isMobile(context);

    final locationParts = <String>[
      if (bh.address.trim().isNotEmpty) bh.address.trim(),
      if (bh.barangay != null && bh.barangay!.trim().isNotEmpty)
        bh.barangay!.trim(),
      if (bh.city.trim().isNotEmpty) bh.city.trim(),
    ];

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => _loadRooms(refresh: true),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 16 : 28,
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
                // Top Back navigation
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => context.go('/owner/boarding-houses'),
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Back to My Boarding Houses'),
                  ),
                ),
                const SizedBox(height: 10),

                // Property Header Banner
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                    boxShadow: AppShadows.card,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(13),
                    child: Container(
                      decoration: const BoxDecoration(
                        border: Border(
                          left: BorderSide(color: AppColors.primary, width: 4),
                        ),
                      ),
                      padding: EdgeInsets.all(compact ? 18 : 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Wrap(
                            spacing: 16,
                            runSpacing: 14,
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 620,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      'ROOM INVENTORY',
                                      style: AppTypography.eyebrow(
                                        color: AppColors.secondary,
                                        size: 10.5,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      bh.name,
                                      style: AppTypography.display(
                                        compact ? 22 : 26,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        const Icon(
                                          Icons.location_on_outlined,
                                          size: 15.5,
                                          color: AppColors.primary,
                                        ),
                                        const SizedBox(width: 5),
                                        Flexible(
                                          child: Text(
                                            locationParts.isNotEmpty
                                                ? locationParts.join(', ')
                                                : 'Address not specified',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyMedium,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: <Widget>[
                                  OutlinedButton.icon(
                                    onPressed: _isRefreshing
                                        ? null
                                        : () => _loadRooms(refresh: true),
                                    icon: _isRefreshing
                                        ? const SizedBox(
                                            width: 15,
                                            height: 15,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: AppColors.primary,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.refresh_rounded,
                                            size: 17,
                                          ),
                                    label: const Text('Refresh'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () => context.go(
                                      '/owner/boarding-houses/${widget.boardingHouseId}/edit',
                                    ),
                                    icon: const Icon(
                                      Icons.edit_location_alt_outlined,
                                      size: 17,
                                    ),
                                    label: const Text('Edit Property'),
                                  ),
                                  GradientButton(
                                    label: 'Add New Room',
                                    icon: Icons.add_rounded,
                                    height: 44,
                                    onPressed: () => context.go(
                                      '/owner/boarding-houses/${widget.boardingHouseId}/rooms/new',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          const Divider(),
                          const SizedBox(height: 14),

                          // Status Filter Chips (All / Available / Occupied)
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: <Widget>[
                              _StatusFilterChip(
                                label: 'All',
                                count: _rooms.length,
                                selected: _statusFilter == 'all',
                                accentColor: AppColors.primary,
                                onTap: () =>
                                    setState(() => _statusFilter = 'all'),
                              ),
                              _StatusFilterChip(
                                label: 'Available',
                                count: availableCount,
                                selected: _statusFilter == 'available',
                                accentColor: AppColors.success,
                                onTap: () =>
                                    setState(() => _statusFilter = 'available'),
                              ),
                              _StatusFilterChip(
                                label: 'Occupied',
                                count: occupiedCount,
                                selected: _statusFilter == 'occupied',
                                accentColor: AppColors.danger,
                                onTap: () =>
                                    setState(() => _statusFilter = 'occupied'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 22),

                // Rooms Grid or Empty State
                if (_rooms.isEmpty)
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                      boxShadow: AppShadows.card,
                    ),
                    child: EmptyStateView(
                      icon: Icons.bed_outlined,
                      title: 'No rooms listed for ${bh.name}',
                      description:
                          'Add your first room with photos, amenities, and get live AI pricing suggestions right in the form.',
                      actionLabel: 'Add New Room',
                      onAction: () => context.go(
                        '/owner/boarding-houses/${widget.boardingHouseId}/rooms/new',
                      ),
                    ),
                  )
                else if (visibleRooms.isEmpty)
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                      boxShadow: AppShadows.card,
                    ),
                    child: EmptyStateView(
                      compact: true,
                      icon: Icons.filter_list_off_rounded,
                      title: 'No $_statusFilter rooms found',
                      description:
                          'Try switching back to "All" to view all rooms in this boarding house.',
                      actionLabel: 'Show All Rooms',
                      onAction: () => setState(() => _statusFilter = 'all'),
                    ),
                  )
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      const spacing = 18.0;
                      final width = constraints.maxWidth;
                      final columns = width >= 1120
                          ? 3
                          : (width >= 680 ? 2 : 1);
                      final cardWidth =
                          (width - spacing * (columns - 1)) / columns;

                      return Wrap(
                        spacing: spacing,
                        runSpacing: spacing,
                        children: visibleRooms.map((room) {
                          return SizedBox(
                            width: cardWidth,
                            child: _OwnerRoomCard(
                              room: room,
                              isDeleting: _deletingRoomId == room.id,
                              onEdit: () =>
                                  context.go('/owner/rooms/${room.id}/edit'),
                              onDelete: () => _confirmAndDeleteRoom(room),
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusFilterChip extends StatelessWidget {
  const _StatusFilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.accentColor,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7.5),
          decoration: BoxDecoration(
            color: selected
                ? accentColor.withValues(alpha: 0.11)
                : AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: selected ? accentColor : AppColors.border,
              width: selected ? 1.3 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? accentColor : AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 7),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 1.5),
                decoration: BoxDecoration(
                  color: selected
                      ? accentColor
                      : AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '$count',
                  style: AppTypography.mono(
                    11,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OwnerRoomCard extends StatefulWidget {
  const _OwnerRoomCard({
    required this.room,
    required this.isDeleting,
    required this.onEdit,
    required this.onDelete,
  });

  final RoomModel room;
  final bool isDeleting;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  State<_OwnerRoomCard> createState() => _OwnerRoomCardState();
}

class _OwnerRoomCardState extends State<_OwnerRoomCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final room = widget.room;
    final capacityText = room.capacity == 1
        ? '1 Person'
        : '${room.capacity} People';

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _hovered ? AppColors.borderStrong : AppColors.border,
          ),
          boxShadow: _hovered ? AppShadows.cardHover : AppShadows.card,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // 16:10 Architectural Photo Framing with Tier & Status badges
              AspectRatio(
                aspectRatio: 16 / 10,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    RoomPhotoImage(
                      photoUrl: room.photoUrl,
                      width: double.infinity,
                      height: double.infinity,
                      borderRadius: BorderRadius.zero,
                    ),
                    Positioned(
                      top: 12,
                      left: 12,
                      child: TierBadge(
                        tier: room.tier,
                        tierLabel: room.tierLabel,
                        compact: true,
                      ),
                    ),
                    Positioned(
                      top: 12,
                      right: 12,
                      child: RoomStatusBadge(status: room.status, compact: true),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // Room Header + Capacity Pill
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            'Room #${room.roomNumber}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.display(
                              18.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8.5,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMuted,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const Icon(
                                Icons.people_outline_rounded,
                                size: 13.5,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 4.5),
                              Text(
                                capacityText,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Large Tabular Mono Monthly Rent Readout
                    Text.rich(
                      TextSpan(
                        children: <InlineSpan>[
                          TextSpan(
                            text: formatPeso(room.price),
                            style: AppTypography.mono(
                              22,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryDark,
                              height: 1.12,
                            ),
                          ),
                          TextSpan(
                            text: ' /mo',
                            style: AppTypography.mono(
                              12.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Amenities
                    AmenityChipList(
                      hasWifi: room.hasWifi,
                      hasAc: room.hasAc,
                      hasBathroom: room.hasBathroom,
                      hasKitchen: room.hasKitchen,
                      hasParking: room.hasParking,
                      compact: true,
                    ),

                    // Warm Sand Description Callout
                    if (room.description != null &&
                        room.description!.trim().isNotEmpty) ...<Widget>[
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(10),
                          border: const Border(
                            left: BorderSide(
                              color: AppColors.primary,
                              width: 3,
                            ),
                          ),
                        ),
                        child: Text(
                          room.description!.trim(),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                                height: 1.45,
                              ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 12),

                    // Clean Edit & Delete Actions
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: widget.isDeleting ? null : widget.onEdit,
                            icon: const Icon(Icons.edit_outlined, size: 17),
                            label: const Text('Edit'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed:
                                widget.isDeleting ? null : widget.onDelete,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.dangerDark,
                              side: BorderSide(
                                color: AppColors.danger.withValues(alpha: 0.34),
                              ),
                              backgroundColor: AppColors.dangerLight.withValues(
                                alpha: 0.45,
                              ),
                            ),
                            icon: widget.isDeleting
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
                                  ),
                            label: Text(
                              widget.isDeleting ? 'Deleting...' : 'Delete',
                            ),
                          ),
                        ),
                      ],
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
