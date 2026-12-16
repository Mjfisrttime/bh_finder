import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/models/models.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import 'admin_repository.dart';

/// Admin boarding houses directory with Search, City, and Owner filters
/// (preserving URL query param sync), high-craft desktop DataTable & refined mobile cards,
/// and CRUD action triggers.
class AdminBhListScreen extends ConsumerStatefulWidget {
  const AdminBhListScreen({super.key});

  @override
  ConsumerState<AdminBhListScreen> createState() => _AdminBhListScreenState();
}

class _AdminBhListScreenState extends ConsumerState<AdminBhListScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  List<BoardingHouseModel> _houses = const <BoardingHouseModel>[];
  List<AdminOwnerSummary> _owners = const <AdminOwnerSummary>[];
  final Set<String> _discoveredCities = <String>{...AppConfig.knownCities};

  String _searchQuery = '';
  String? _selectedCity;
  int? _selectedOwnerId;

  bool _isLoading = true;
  bool _isDeleting = false;
  int? _deletingId;
  Object? _error;
  bool _initializedFromUri = false;

  @override
  void initState() {
    super.initState();
    _loadOwners();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedFromUri) {
      _initializedFromUri = true;
      final router = GoRouter.maybeOf(context);
      final uri = router?.routerDelegate.currentConfiguration.uri;
      final ownerParam = uri?.queryParameters['owner_id'];
      final cityParam = uri?.queryParameters['city'];
      if (ownerParam != null && ownerParam.isNotEmpty) {
        _selectedOwnerId = int.tryParse(ownerParam);
      }
      if (cityParam != null && cityParam.trim().isNotEmpty) {
        _selectedCity = cityParam.trim();
        _discoveredCities.add(_selectedCity!);
      }
      _loadBoardingHouses();
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadOwners() async {
    try {
      final owners = await ref.read(adminRepositoryProvider).getOwners();
      if (!mounted) return;
      setState(() {
        _owners = owners;
      });
    } catch (_) {
      // Owners dropdown remains optional if owners fetch fails transiently.
    }
  }

  Future<void> _loadBoardingHouses() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final houses = await ref.read(adminRepositoryProvider).getBoardingHouses(
            search: _searchQuery,
            city: _selectedCity,
            ownerId: _selectedOwnerId,
          );
      if (!mounted) return;
      setState(() {
        _houses = houses;
        for (final bh in houses) {
          if (bh.city.trim().isNotEmpty) {
            _discoveredCities.add(bh.city.trim());
          }
        }
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      final trimmed = value.trim();
      if (trimmed != _searchQuery) {
        setState(() => _searchQuery = trimmed);
        _loadBoardingHouses();
      }
    });
  }

  bool get _hasActiveFilters =>
      _searchQuery.isNotEmpty ||
      (_selectedCity != null && _selectedCity!.isNotEmpty) ||
      _selectedOwnerId != null;

  void _clearFilters() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _selectedCity = null;
      _selectedOwnerId = null;
    });

    final router = GoRouter.maybeOf(context);
    final currentUri = router?.routerDelegate.currentConfiguration.uri;
    if (currentUri != null && currentUri.queryParameters.isNotEmpty) {
      context.go('/admin/boarding-houses');
      return;
    }

    _loadBoardingHouses();
  }

  Future<void> _confirmAndDelete(BoardingHouseModel bh) async {
    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: 'Delete Boarding House?',
      message:
          'Are you sure you want to permanently delete "${bh.name}" '
          'and all ${bh.roomsCount} associated room(s) including photos? '
          'This action cannot be undone.',
      confirmLabel: 'Delete Property',
    );

    if (!confirmed || !mounted) return;

    setState(() {
      _isDeleting = true;
      _deletingId = bh.id;
    });

    try {
      await ref.read(adminRepositoryProvider).deleteBoardingHouse(bh.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Deleted "${bh.name}" successfully.'),
          backgroundColor: AppColors.successDark,
        ),
      );
      setState(() {
        _isDeleting = false;
        _deletingId = null;
      });
      await _loadBoardingHouses();
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isDeleting = false;
        _deletingId = null;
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
        _deletingId = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete boarding house: $error'),
          backgroundColor: AppColors.dangerDark,
        ),
      );
    }
  }

  String _resolveOwnerLabel(BoardingHouseModel bh) {
    if (bh.ownerName != null && bh.ownerName!.isNotEmpty) {
      return bh.ownerName!;
    }
    for (final owner in _owners) {
      if (owner.id == bh.ownerId) return owner.fullName;
    }
    return 'Owner #${bh.ownerId}';
  }

  String? _resolveOwnerEmail(BoardingHouseModel bh) {
    if (bh.ownerEmail != null && bh.ownerEmail!.isNotEmpty) {
      return bh.ownerEmail;
    }
    for (final owner in _owners) {
      if (owner.id == bh.ownerId) return owner.email;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final mobile = isMobile(context);
    final sortedCities = _discoveredCities.toList()..sort();

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async {
        await Future.wait(<Future<void>>[
          _loadOwners(),
          _loadBoardingHouses(),
        ]);
      },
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
                // Editorial Header Row
                Wrap(
                  spacing: 16,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: <Widget>[
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'PROPERTY DIRECTORY',
                          style: AppTypography.eyebrow(),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            Text(
                              'Manage Boarding Houses',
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
                                  color: AppColors.primary.withValues(
                                    alpha: 0.24,
                                  ),
                                ),
                              ),
                              child: Text(
                                '${_houses.length} ${_houses.length == 1 ? 'Property' : 'Properties'}',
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
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        OutlinedButton.icon(
                          onPressed: _isLoading ? null : _loadBoardingHouses,
                          icon: const Icon(Icons.refresh_rounded, size: 17),
                          label: const Text('Refresh'),
                        ),
                        GradientButton(
                          label: 'Add New',
                          icon: Icons.add_business_rounded,
                          onPressed: () =>
                              context.go('/admin/boarding-houses/new'),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Architectural White Filter Bar
                Container(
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
                      final validOwnerValue = _owners
                              .any((o) => o.id == _selectedOwnerId)
                          ? _selectedOwnerId
                          : null;

                      final searchField = TextField(
                        controller: _searchController,
                        onChanged: _onSearchChanged,
                        decoration: InputDecoration(
                          hintText: 'Search by name, address, or barangay...',
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            size: 19,
                            color: AppColors.textMuted,
                          ),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  tooltip: 'Clear search',
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                  ),
                                  onPressed: () {
                                    _searchDebounce?.cancel();
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                    _loadBoardingHouses();
                                  },
                                )
                              : null,
                        ),
                      );

                      final cityDropdown = DropdownButtonFormField<String?>(
                        key: ValueKey<String?>('bh_city_$_selectedCity'),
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
                              child: Text(
                                city,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() => _selectedCity = value);
                          _loadBoardingHouses();
                        },
                      );

                      final ownerDropdown = DropdownButtonFormField<int?>(
                        key: ValueKey<String>(
                          'bh_owner_${validOwnerValue}_${_owners.length}',
                        ),
                        initialValue: validOwnerValue,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Owner',
                          prefixIcon: Icon(
                            Icons.person_outline_rounded,
                            size: 19,
                            color: AppColors.textMuted,
                          ),
                        ),
                        items: <DropdownMenuItem<int?>>[
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('All Owners'),
                          ),
                          ..._owners.map(
                            (owner) => DropdownMenuItem<int?>(
                              value: owner.id,
                              child: Text(
                                '${owner.fullName} (${owner.boardingHousesCount})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() => _selectedOwnerId = value);
                          _loadBoardingHouses();
                        },
                      );

                      if (wide) {
                        return Row(
                          children: <Widget>[
                            Expanded(flex: 5, child: searchField),
                            const SizedBox(width: 12),
                            Expanded(flex: 3, child: cityDropdown),
                            const SizedBox(width: 12),
                            Expanded(flex: 4, child: ownerDropdown),
                            if (_hasActiveFilters) ...<Widget>[
                              const SizedBox(width: 12),
                              OutlinedButton.icon(
                                onPressed: _clearFilters,
                                icon: const Icon(
                                  Icons.filter_alt_off_rounded,
                                  size: 16,
                                ),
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
                          const SizedBox(height: 12),
                          cityDropdown,
                          const SizedBox(height: 12),
                          ownerDropdown,
                          if (_hasActiveFilters) ...<Widget>[
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerRight,
                              child: OutlinedButton.icon(
                                onPressed: _clearFilters,
                                icon: const Icon(
                                  Icons.filter_alt_off_rounded,
                                  size: 16,
                                ),
                                label: const Text('Clear Filters'),
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),

                const SizedBox(height: 20),

                // Content Body
                if (_isLoading)
                  _SurfaceShell(
                    child: const LoadingView(
                      message: 'Loading boarding houses...',
                    ),
                  )
                else if (_error != null)
                  _SurfaceShell(
                    child: ErrorStateView(
                      title: 'Failed to load boarding houses',
                      error: _error,
                      onRetry: _loadBoardingHouses,
                    ),
                  )
                else if (_houses.isEmpty)
                  _SurfaceShell(
                    child: EmptyStateView(
                      icon: Icons.home_work_outlined,
                      title: _hasActiveFilters
                          ? 'No matching boarding houses'
                          : 'No boarding houses yet',
                      description: _hasActiveFilters
                          ? 'Try adjusting or clearing your search, city, or owner filters.'
                          : 'Add the first boarding house property to begin listing rooms.',
                      actionLabel: _hasActiveFilters
                          ? 'Clear Filters'
                          : 'Add Boarding House',
                      onAction: _hasActiveFilters
                          ? _clearFilters
                          : () => context.go('/admin/boarding-houses/new'),
                    ),
                  )
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth >= 920) {
                        return _DesktopBoardingHousesTable(
                          houses: _houses,
                          isDeleting: _isDeleting,
                          deletingId: _deletingId,
                          ownerNameBuilder: _resolveOwnerLabel,
                          ownerEmailBuilder: _resolveOwnerEmail,
                          onManageRooms: (bh) => context.go(
                            '/admin/boarding-houses/${bh.id}/rooms',
                          ),
                          onEdit: (bh) =>
                              context.go('/admin/boarding-houses/${bh.id}/edit'),
                          onDelete: _confirmAndDelete,
                        );
                      }
                      return _MobileBoardingHousesList(
                        houses: _houses,
                        isDeleting: _isDeleting,
                        deletingId: _deletingId,
                        ownerNameBuilder: _resolveOwnerLabel,
                        ownerEmailBuilder: _resolveOwnerEmail,
                        onManageRooms: (bh) =>
                            context.go('/admin/boarding-houses/${bh.id}/rooms'),
                        onEdit: (bh) =>
                            context.go('/admin/boarding-houses/${bh.id}/edit'),
                        onDelete: _confirmAndDelete,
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
}

class _SurfaceShell extends StatelessWidget {
  const _SurfaceShell({required this.child});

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

class _DesktopBoardingHousesTable extends StatelessWidget {
  const _DesktopBoardingHousesTable({
    required this.houses,
    required this.isDeleting,
    required this.deletingId,
    required this.ownerNameBuilder,
    required this.ownerEmailBuilder,
    required this.onManageRooms,
    required this.onEdit,
    required this.onDelete,
  });

  final List<BoardingHouseModel> houses;
  final bool isDeleting;
  final int? deletingId;
  final String Function(BoardingHouseModel bh) ownerNameBuilder;
  final String? Function(BoardingHouseModel bh) ownerEmailBuilder;
  final ValueChanged<BoardingHouseModel> onManageRooms;
  final ValueChanged<BoardingHouseModel> onEdit;
  final ValueChanged<BoardingHouseModel> onDelete;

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
          constraints: const BoxConstraints(minWidth: 1020),
          child: DataTable(
            headingRowColor:
                const WidgetStatePropertyAll<Color>(AppColors.surfaceMuted),
            headingRowHeight: 46,
            dataRowMinHeight: 68,
            dataRowMaxHeight: 84,
            columnSpacing: 20,
            horizontalMargin: 20,
            dividerThickness: 1,
            columns: const <DataColumn>[
              DataColumn(label: Text('PROPERTY', style: _colHeaderStyle)),
              DataColumn(label: Text('OWNER', style: _colHeaderStyle)),
              DataColumn(label: Text('CITY', style: _colHeaderStyle)),
              DataColumn(label: Text('ADDRESS', style: _colHeaderStyle)),
              DataColumn(label: Text('ROOMS', style: _colHeaderStyle)),
              DataColumn(label: Text('CONTACT', style: _colHeaderStyle)),
              DataColumn(label: Text('ACTIONS', style: _colHeaderStyle)),
            ],
            rows: houses.map((bh) {
              final deletingThis = isDeleting && deletingId == bh.id;
              final ownerName = ownerNameBuilder(bh);
              final ownerEmail = ownerEmailBuilder(bh);
              final fullAddress = bh.barangay != null && bh.barangay!.isNotEmpty
                  ? '${bh.address}, Brgy. ${bh.barangay}'
                  : bh.address;

              return DataRow(
                cells: <DataCell>[
                  // 1. Property Name + GPS pin status
                  DataCell(
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 210),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            bh.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                              fontSize: 13.8,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                bh.hasCoordinates
                                    ? Icons.location_on_rounded
                                    : Icons.location_off_outlined,
                                size: 12.5,
                                color: bh.hasCoordinates
                                    ? AppColors.success
                                    : AppColors.textMuted,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                bh.hasCoordinates ? 'Map pinned' : 'No GPS pin',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: bh.hasCoordinates
                                      ? AppColors.successDark
                                      : AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  // 2. Owner
                  DataCell(
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 175),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            ownerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                              fontSize: 13.3,
                            ),
                          ),
                          if (ownerEmail != null)
                            Text(
                              ownerEmail,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  // 3. City tag
                  DataCell(_CityTag(city: bh.city)),
                  // 4. Address
                  DataCell(
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 210),
                      child: Tooltip(
                        message: fullAddress,
                        child: Text(
                          fullAddress,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.8,
                            color: AppColors.textSecondary,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ),
                  ),
                  // 5. Mono Rooms count badge
                  DataCell(
                    _RoomsCountBadge(
                      total: bh.roomsCount,
                      available: bh.availableRoomsCount,
                    ),
                  ),
                  // 6. Mono Contact
                  DataCell(
                    Text(
                      bh.contactNumber ?? '—',
                      style: AppTypography.mono(
                        12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  // 7. Compact Actions
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        TextButton.icon(
                          onPressed:
                              deletingThis ? null : () => onManageRooms(bh),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            backgroundColor: AppColors.primaryLight,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: BorderSide(
                                color: AppColors.primary.withValues(alpha: 0.2),
                              ),
                            ),
                          ),
                          icon: const Icon(
                            Icons.meeting_room_outlined,
                            size: 15,
                          ),
                          label: const Text(
                            'Rooms',
                            style: TextStyle(fontSize: 12.5),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          tooltip: 'Edit property',
                          onPressed: deletingThis ? null : () => onEdit(bh),
                          style: IconButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: const BorderSide(color: AppColors.border),
                            ),
                            padding: const EdgeInsets.all(7),
                            minimumSize: const Size(34, 34),
                          ),
                          icon: const Icon(
                            Icons.edit_outlined,
                            size: 17,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          tooltip: 'Delete property',
                          onPressed: deletingThis ? null : () => onDelete(bh),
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

class _MobileBoardingHousesList extends StatelessWidget {
  const _MobileBoardingHousesList({
    required this.houses,
    required this.isDeleting,
    required this.deletingId,
    required this.ownerNameBuilder,
    required this.ownerEmailBuilder,
    required this.onManageRooms,
    required this.onEdit,
    required this.onDelete,
  });

  final List<BoardingHouseModel> houses;
  final bool isDeleting;
  final int? deletingId;
  final String Function(BoardingHouseModel bh) ownerNameBuilder;
  final String? Function(BoardingHouseModel bh) ownerEmailBuilder;
  final ValueChanged<BoardingHouseModel> onManageRooms;
  final ValueChanged<BoardingHouseModel> onEdit;
  final ValueChanged<BoardingHouseModel> onDelete;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: houses.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final bh = houses[index];
        final deletingThis = isDeleting && deletingId == bh.id;
        final ownerName = ownerNameBuilder(bh);
        final ownerEmail = ownerEmailBuilder(bh);

        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadows.card,
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                bh.name,
                style: AppTypography.display(17.5, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: <Widget>[
                  _CityTag(city: bh.city),
                  _RoomsCountBadge(
                    total: bh.roomsCount,
                    available: bh.availableRoomsCount,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _MetaRow(
                icon: Icons.person_outline_rounded,
                text: ownerEmail != null
                    ? '$ownerName • $ownerEmail'
                    : ownerName,
              ),
              const SizedBox(height: 6),
              _MetaRow(
                icon: Icons.location_on_outlined,
                text: bh.barangay != null && bh.barangay!.isNotEmpty
                    ? '${bh.address}, Brgy. ${bh.barangay}'
                    : bh.address,
              ),
              const SizedBox(height: 6),
              _MetaRow(
                icon: Icons.phone_outlined,
                text: bh.contactNumber ?? 'No contact number',
                mono: bh.contactNumber != null,
              ),
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  FilledButton.icon(
                    onPressed: deletingThis ? null : () => onManageRooms(bh),
                    icon: const Icon(Icons.meeting_room_outlined, size: 16),
                    label: const Text('Rooms'),
                  ),
                  OutlinedButton.icon(
                    onPressed: deletingThis ? null : () => onEdit(bh),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit'),
                  ),
                  OutlinedButton.icon(
                    onPressed: deletingThis ? null : () => onDelete(bh),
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
                        : const Icon(Icons.delete_outline_rounded, size: 16),
                    label: const Text('Delete'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CityTag extends StatelessWidget {
  const _CityTag({required this.city});

  final String city;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.22)),
      ),
      child: Text(
        city,
        style: const TextStyle(
          color: AppColors.primary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _RoomsCountBadge extends StatelessWidget {
  const _RoomsCountBadge({
    required this.total,
    required this.available,
  });

  final int total;
  final int available;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(
            Icons.bed_outlined,
            size: 13.5,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: 5),
          Text(
            '$total total',
            style: AppTypography.mono(
              11.8,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          if (total > 0) ...<Widget>[
            const Text(
              ' · ',
              style: TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
            Text(
              '$available avail',
              style: AppTypography.mono(
                11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.successDark,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.icon,
    required this.text,
    this.mono = false,
  });

  final IconData icon;
  final String text;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 15, color: AppColors.textMuted),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: mono
                ? AppTypography.mono(
                    12.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  )
                : const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
          ),
        ),
      ],
    );
  }
}
