import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/models/models.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import 'owner_repository.dart';

/// Displays all boarding houses owned by the logged-in owner with search,
/// city filter, tabular room inventory counts, and CRUD actions.
class OwnerBhListScreen extends ConsumerStatefulWidget {
  const OwnerBhListScreen({super.key});

  @override
  ConsumerState<OwnerBhListScreen> createState() => _OwnerBhListScreenState();
}

class _OwnerBhListScreenState extends ConsumerState<OwnerBhListScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  List<BoardingHouseModel> _houses = const <BoardingHouseModel>[];
  final Set<String> _discoveredCities = <String>{...AppConfig.knownCities};
  String _selectedCity = 'All';
  bool _isLoading = true;
  bool _isRefreshing = false;
  int? _deletingId;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _loadBoardingHouses();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadBoardingHouses({bool refresh = false}) async {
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
          .getBoardingHouses(
            search: _searchController.text,
            city: _selectedCity == 'All' ? null : _selectedCity,
          );
      if (!mounted) return;
      setState(() {
        _houses = result;
        for (final bh in result) {
          final city = bh.city.trim();
          if (city.isNotEmpty) {
            _discoveredCities.add(city);
          }
        }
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

  void _onSearchChanged(String _) {
    _searchDebounce?.cancel();
    setState(() {});
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      _loadBoardingHouses(refresh: true);
    });
  }

  void _clearFilters() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() {
      _selectedCity = 'All';
    });
    _loadBoardingHouses(refresh: true);
  }

  Future<void> _confirmAndDelete(BoardingHouseModel bh) async {
    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: 'Delete Boarding House',
      message:
          'Are you sure you want to delete "${bh.name}"? This will also permanently remove all ${bh.roomsCount} ${bh.roomsCount == 1 ? 'room' : 'rooms'} and their uploaded photos.',
      confirmLabel: 'Delete Property',
    );
    if (!confirmed || !mounted) return;

    setState(() => _deletingId = bh.id);
    try {
      await ref.read(ownerRepositoryProvider).deleteBoardingHouse(bh.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.successDark,
          content: Text('Deleted "${bh.name}" successfully.'),
        ),
      );
      await _loadBoardingHouses(refresh: true);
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
          content: Text('Failed to delete boarding house: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _deletingId = null);
      }
    }
  }

  bool get _hasActiveFilters =>
      _searchController.text.trim().isNotEmpty || _selectedCity != 'All';

  @override
  Widget build(BuildContext context) {
    final cityOptions = <String>[
      'All',
      ..._discoveredCities.toList()..sort(),
    ];
    if (!cityOptions.contains(_selectedCity)) {
      cityOptions.add(_selectedCity);
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => _loadBoardingHouses(refresh: true),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(
          horizontal: isMobile(context) ? 16 : 28,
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
                // Clean #FFFFFF Architectural Filter Toolbar
                Container(
                  padding: EdgeInsets.all(isMobile(context) ? 18 : 22),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                    boxShadow: AppShadows.card,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Wrap(
                        spacing: 14,
                        runSpacing: 12,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'PROPERTY PORTFOLIO',
                                style: AppTypography.eyebrow(
                                  color: AppColors.secondary,
                                  size: 10.5,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Wrap(
                                spacing: 10,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: <Widget>[
                                  Text(
                                    'My Boarding Houses',
                                    style: AppTypography.display(
                                      22,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 3.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryLight,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: AppColors.primary
                                            .withValues(alpha: 0.22),
                                      ),
                                    ),
                                    child: Text(
                                      '${_houses.length}',
                                      style: AppTypography.mono(
                                        12,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primaryDark,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Manage property locations, contact details, and room inventory',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              OutlinedButton.icon(
                                onPressed: _isRefreshing
                                    ? null
                                    : () => _loadBoardingHouses(refresh: true),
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
                              GradientButton(
                                label: 'Add New',
                                icon: Icons.add_rounded,
                                height: 44,
                                onPressed: () =>
                                    context.go('/owner/boarding-houses/new'),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      const Divider(),
                      const SizedBox(height: 16),

                      // Search & City filter row
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final stacked = constraints.maxWidth < 620;
                          final searchField = TextField(
                            controller: _searchController,
                            onChanged: _onSearchChanged,
                            onSubmitted: (_) =>
                                _loadBoardingHouses(refresh: true),
                            decoration: InputDecoration(
                              hintText:
                                  'Search by boarding house name, address, or barangay...',
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                color: AppColors.textMuted,
                                size: 20,
                              ),
                              suffixIcon: _searchController.text.isNotEmpty
                                  ? IconButton(
                                      tooltip: 'Clear search',
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        size: 18,
                                      ),
                                      onPressed: () {
                                        _searchController.clear();
                                        _loadBoardingHouses(refresh: true);
                                      },
                                    )
                                  : null,
                            ),
                          );

                          final cityDropdown = DropdownButtonFormField<String>(
                            key: ValueKey<String>(
                              'city_filter_$_selectedCity',
                            ),
                            initialValue: _selectedCity,
                            decoration: const InputDecoration(
                              labelText: 'Filter by City',
                              prefixIcon: Icon(
                                Icons.location_city_rounded,
                                color: AppColors.textMuted,
                                size: 20,
                              ),
                            ),
                            items: cityOptions
                                .map(
                                  (city) => DropdownMenuItem<String>(
                                    value: city,
                                    child: Text(
                                      city == 'All' ? 'All Cities' : city,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value == null || value == _selectedCity) {
                                return;
                              }
                              setState(() => _selectedCity = value);
                              _loadBoardingHouses(refresh: true);
                            },
                          );

                          if (stacked) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                searchField,
                                const SizedBox(height: 12),
                                cityDropdown,
                                if (_hasActiveFilters) ...<Widget>[
                                  const SizedBox(height: 8),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton.icon(
                                      onPressed: _clearFilters,
                                      icon: const Icon(
                                        Icons.filter_alt_off_outlined,
                                        size: 18,
                                      ),
                                      label: const Text('Reset Filters'),
                                    ),
                                  ),
                                ],
                              ],
                            );
                          }

                          return Row(
                            children: <Widget>[
                              Expanded(flex: 7, child: searchField),
                              const SizedBox(width: 12),
                              Expanded(flex: 4, child: cityDropdown),
                              if (_hasActiveFilters) ...<Widget>[
                                const SizedBox(width: 10),
                                TextButton.icon(
                                  onPressed: _clearFilters,
                                  icon: const Icon(
                                    Icons.filter_alt_off_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('Reset'),
                                ),
                              ],
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                // Content area
                if (_isLoading)
                  const LoadingView(message: 'Loading your boarding houses...')
                else if (_error != null)
                  ErrorStateView(
                    title: 'Could not load boarding houses',
                    error: _error,
                    onRetry: _loadBoardingHouses,
                  )
                else if (_houses.isEmpty)
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                      boxShadow: AppShadows.card,
                    ),
                    child: EmptyStateView(
                      icon: _hasActiveFilters
                          ? Icons.search_off_rounded
                          : Icons.home_work_outlined,
                      title: _hasActiveFilters
                          ? 'No matching boarding houses'
                          : 'No boarding houses listed yet',
                      description: _hasActiveFilters
                          ? 'Try adjusting your search keywords or selecting a different city filter.'
                          : 'Register your first boarding house with its map location to begin listing rooms.',
                      actionLabel: _hasActiveFilters
                          ? 'Clear Filters'
                          : 'Add Boarding House',
                      onAction: _hasActiveFilters
                          ? _clearFilters
                          : () => context.go('/owner/boarding-houses/new'),
                    ),
                  )
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      const spacing = 18.0;
                      final columns = constraints.maxWidth >= 960 ? 2 : 1;
                      final cardWidth =
                          (constraints.maxWidth - spacing * (columns - 1)) /
                              columns;

                      return Wrap(
                        spacing: spacing,
                        runSpacing: spacing,
                        children: _houses.map((bh) {
                          return SizedBox(
                            width: cardWidth,
                            child: _BoardingHouseCard(
                              bh: bh,
                              isDeleting: _deletingId == bh.id,
                              onManageRooms: () => context.go(
                                '/owner/boarding-houses/${bh.id}/rooms',
                              ),
                              onEdit: () => context.go(
                                '/owner/boarding-houses/${bh.id}/edit',
                              ),
                              onDelete: () => _confirmAndDelete(bh),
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

class _BoardingHouseCard extends StatefulWidget {
  const _BoardingHouseCard({
    required this.bh,
    required this.isDeleting,
    required this.onManageRooms,
    required this.onEdit,
    required this.onDelete,
  });

  final BoardingHouseModel bh;
  final bool isDeleting;
  final VoidCallback onManageRooms;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  State<_BoardingHouseCard> createState() => _BoardingHouseCardState();
}

class _BoardingHouseCardState extends State<_BoardingHouseCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bh = widget.bh;
    final locationParts = <String>[
      if (bh.address.trim().isNotEmpty) bh.address.trim(),
      if (bh.barangay != null && bh.barangay!.trim().isNotEmpty)
        bh.barangay!.trim(),
      if (bh.city.trim().isNotEmpty) bh.city.trim(),
    ];

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _hovered ? AppColors.borderStrong : AppColors.border,
          ),
          boxShadow: _hovered ? AppShadows.cardHover : AppShadows.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Header row: Architectural mark + Fraunces property name + Mono inventory pills
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.24),
                    ),
                  ),
                  child: const Icon(
                    Icons.apartment_rounded,
                    color: AppColors.primary,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        bh.name,
                        style: AppTypography.display(
                          18.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 7,
                        runSpacing: 6,
                        children: <Widget>[
                          _BadgeChip(
                            icon: Icons.meeting_room_outlined,
                            label:
                                '${bh.roomsCount} ${bh.roomsCount == 1 ? 'room' : 'rooms'}',
                            bg: AppColors.primaryLight,
                            fg: AppColors.primaryDark,
                            borderColor:
                                AppColors.primary.withValues(alpha: 0.22),
                            mono: true,
                          ),
                          _BadgeChip(
                            icon: Icons.check_circle_outline_rounded,
                            label: '${bh.availableRoomsCount} available',
                            bg: bh.availableRoomsCount > 0
                                ? AppColors.successLight
                                : AppColors.surfaceMuted,
                            fg: bh.availableRoomsCount > 0
                                ? AppColors.successDark
                                : AppColors.textMuted,
                            borderColor: bh.availableRoomsCount > 0
                                ? AppColors.success.withValues(alpha: 0.26)
                                : AppColors.border,
                            mono: true,
                          ),
                          _BadgeChip(
                            icon: bh.hasCoordinates
                                ? Icons.pin_drop_outlined
                                : Icons.location_off_outlined,
                            label: bh.hasCoordinates ? 'Map Pinned' : 'No Pin',
                            bg: bh.hasCoordinates
                                ? AppColors.infoLight
                                : AppColors.warningLight,
                            fg: bh.hasCoordinates
                                ? AppColors.info
                                : AppColors.warningDark,
                            borderColor: bh.hasCoordinates
                                ? AppColors.info.withValues(alpha: 0.24)
                                : AppColors.warning.withValues(alpha: 0.28),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Location pin metadata
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    locationParts.isNotEmpty
                        ? locationParts.join(', ')
                        : 'Address not specified',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textPrimary,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Contact number in JetBrains Mono
            Row(
              children: <Widget>[
                const Icon(
                  Icons.phone_outlined,
                  size: 15.5,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    (bh.contactNumber != null &&
                            bh.contactNumber!.trim().isNotEmpty)
                        ? bh.contactNumber!.trim()
                        : 'No contact number provided',
                    style: (bh.contactNumber != null &&
                            bh.contactNumber!.trim().isNotEmpty)
                        ? AppTypography.mono(
                            12.8,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          )
                        : Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textMuted,
                            ),
                  ),
                ),
              ],
            ),

            if (bh.description != null &&
                bh.description!.trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: 13),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  bh.description!.trim(),
                  maxLines: 2,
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
            const SizedBox(height: 14),

            // 3 Crisp Action Buttons: Rooms, Edit, Delete
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: <Widget>[
                FilledButton.icon(
                  onPressed: widget.isDeleting ? null : widget.onManageRooms,
                  icon: const Icon(Icons.meeting_room_outlined, size: 17),
                  label: const Text('Rooms'),
                ),
                OutlinedButton.icon(
                  onPressed: widget.isDeleting ? null : widget.onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  label: const Text('Edit'),
                ),
                OutlinedButton.icon(
                  onPressed: widget.isDeleting ? null : widget.onDelete,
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
                      : const Icon(Icons.delete_outline_rounded, size: 17),
                  label: Text(widget.isDeleting ? 'Deleting...' : 'Delete'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgeChip extends StatelessWidget {
  const _BadgeChip({
    required this.icon,
    required this.label,
    required this.bg,
    required this.fg,
    required this.borderColor,
    this.mono = false,
  });

  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;
  final Color borderColor;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.5, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 12.5, color: fg),
          const SizedBox(width: 4.5),
          Text(
            label,
            style: mono
                ? AppTypography.mono(
                    11.2,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  )
                : TextStyle(
                    fontFamily: AppTypography.bodyFamily,
                    color: fg,
                    fontSize: 11.2,
                    fontWeight: FontWeight.w700,
                  ),
          ),
        ],
      ),
    );
  }
}
