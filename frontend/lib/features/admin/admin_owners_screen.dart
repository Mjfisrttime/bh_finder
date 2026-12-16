import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/models.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/widgets.dart';
import 'admin_repository.dart';

enum _OwnerSortOption {
  newest,
  mostProperties,
  mostRooms,
  nameAsc,
}

/// Admin directory of registered boarding house owners with executive KPI summary,
/// search/sort toolbar, refined DataTable/cards, and quick filter jump into
/// `/admin/boarding-houses?owner_id=...`.
class AdminOwnersScreen extends ConsumerStatefulWidget {
  const AdminOwnersScreen({super.key});

  @override
  ConsumerState<AdminOwnersScreen> createState() => _AdminOwnersScreenState();
}

class _AdminOwnersScreenState extends ConsumerState<AdminOwnersScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<AdminOwnerSummary> _owners = const <AdminOwnerSummary>[];
  String _searchQuery = '';
  _OwnerSortOption _sortBy = _OwnerSortOption.mostProperties;
  bool _isLoading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _loadOwners();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadOwners() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final owners = await ref.read(adminRepositoryProvider).getOwners();
      if (!mounted) return;
      setState(() {
        _owners = owners;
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

  List<AdminOwnerSummary> get _filteredOwners {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = q.isEmpty
        ? List<AdminOwnerSummary>.from(_owners)
        : _owners.where((owner) {
            return owner.fullName.toLowerCase().contains(q) ||
                owner.email.toLowerCase().contains(q) ||
                (owner.phone ?? '').toLowerCase().contains(q);
          }).toList();

    switch (_sortBy) {
      case _OwnerSortOption.mostProperties:
        filtered.sort(
          (a, b) => b.boardingHousesCount.compareTo(a.boardingHousesCount),
        );
        break;
      case _OwnerSortOption.mostRooms:
        filtered.sort((a, b) => b.roomsCount.compareTo(a.roomsCount));
        break;
      case _OwnerSortOption.nameAsc:
        filtered.sort(
          (a, b) => a.fullName.toLowerCase().compareTo(
                b.fullName.toLowerCase(),
              ),
        );
        break;
      case _OwnerSortOption.newest:
        filtered.sort(
          (a, b) => (b.createdAt ?? '').compareTo(a.createdAt ?? ''),
        );
        break;
    }
    return filtered;
  }

  String _initialsFor(AdminOwnerSummary owner) {
    final parts = owner.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      return owner.email.isNotEmpty ? owner.email[0].toUpperCase() : 'O';
    }
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final mobile = isMobile(context);
    final visibleOwners = _filteredOwners;
    final totalProperties = _owners.fold<int>(
      0,
      (sum, o) => sum + o.boardingHousesCount,
    );
    final totalRooms = _owners.fold<int>(0, (sum, o) => sum + o.roomsCount);

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _loadOwners,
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
                // Editorial Header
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
                          'PORTFOLIO PARTNERS',
                          style: AppTypography.eyebrow(),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            Text(
                              'Registered Owners',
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
                                '${_owners.length} ${_owners.length == 1 ? 'Owner' : 'Owners'}',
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
                          onPressed: _isLoading ? null : _loadOwners,
                          icon: const Icon(Icons.refresh_rounded, size: 17),
                          label: const Text('Refresh'),
                        ),
                        GradientButton(
                          label: 'Add Boarding House',
                          icon: Icons.add_business_rounded,
                          onPressed: () =>
                              context.go('/admin/boarding-houses/new'),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Executive KPI Summary Strip (mono values via StatKpiCard)
                LayoutBuilder(
                  builder: (context, constraints) {
                    const spacing = 16.0;
                    final width = constraints.maxWidth;
                    final cols = width >= 680 ? 3 : 1;
                    final itemWidth = (width - spacing * (cols - 1)) / cols;

                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: <Widget>[
                        SizedBox(
                          width: itemWidth,
                          child: StatKpiCard(
                            icon: Icons.people_rounded,
                            label: 'Total Owners',
                            value: '${_owners.length}',
                            accentColor: AppColors.secondary,
                            subtitle: 'Registered property partner accounts',
                          ),
                        ),
                        SizedBox(
                          width: itemWidth,
                          child: StatKpiCard(
                            icon: Icons.home_work_rounded,
                            label: 'Total Properties',
                            value: '$totalProperties',
                            accentColor: AppColors.primary,
                            subtitle: 'Boarding houses managed by owners',
                            onTap: () => context.go('/admin/boarding-houses'),
                          ),
                        ),
                        SizedBox(
                          width: itemWidth,
                          child: StatKpiCard(
                            icon: Icons.meeting_room_rounded,
                            label: 'Total Rooms',
                            value: '$totalRooms',
                            accentColor: AppColors.info,
                            subtitle: 'Combined active room inventory',
                            onTap: () => context.go('/admin/rooms'),
                          ),
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 20),

                // Search & Sort Toolbar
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
                      final wide = constraints.maxWidth >= 680;
                      final searchField = TextField(
                        controller: _searchController,
                        onChanged: (value) =>
                            setState(() => _searchQuery = value),
                        decoration: InputDecoration(
                          hintText: 'Search by owner name, email, or phone...',
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            size: 19,
                            color: AppColors.textMuted,
                          ),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  tooltip: 'Clear search',
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                  ),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                )
                              : null,
                        ),
                      );

                      final sortField =
                          DropdownButtonFormField<_OwnerSortOption>(
                        key: ValueKey<_OwnerSortOption>(_sortBy),
                        initialValue: _sortBy,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Sort By',
                          prefixIcon: Icon(
                            Icons.sort_rounded,
                            size: 19,
                            color: AppColors.textMuted,
                          ),
                        ),
                        items: const <DropdownMenuItem<_OwnerSortOption>>[
                          DropdownMenuItem<_OwnerSortOption>(
                            value: _OwnerSortOption.mostProperties,
                            child: Text('Most Properties'),
                          ),
                          DropdownMenuItem<_OwnerSortOption>(
                            value: _OwnerSortOption.mostRooms,
                            child: Text('Most Rooms'),
                          ),
                          DropdownMenuItem<_OwnerSortOption>(
                            value: _OwnerSortOption.nameAsc,
                            child: Text('Name (A–Z)'),
                          ),
                          DropdownMenuItem<_OwnerSortOption>(
                            value: _OwnerSortOption.newest,
                            child: Text('Newest Registered'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _sortBy = value);
                          }
                        },
                      );

                      if (wide) {
                        return Row(
                          children: <Widget>[
                            Expanded(flex: 7, child: searchField),
                            const SizedBox(width: 12),
                            Expanded(flex: 4, child: sortField),
                          ],
                        );
                      }
                      return Column(
                        children: <Widget>[
                          searchField,
                          const SizedBox(height: 12),
                          sortField,
                        ],
                      );
                    },
                  ),
                ),

                const SizedBox(height: 20),

                // Content
                if (_isLoading)
                  const _OwnersSurfaceBox(
                    child: LoadingView(message: 'Loading owners directory...'),
                  )
                else if (_error != null)
                  _OwnersSurfaceBox(
                    child: ErrorStateView(
                      title: 'Failed to load registered owners',
                      error: _error,
                      onRetry: _loadOwners,
                    ),
                  )
                else if (visibleOwners.isEmpty)
                  _OwnersSurfaceBox(
                    child: EmptyStateView(
                      icon: Icons.people_outline_rounded,
                      title: _searchQuery.isNotEmpty
                          ? 'No matching owners'
                          : 'No registered owners yet',
                      description: _searchQuery.isNotEmpty
                          ? 'No owner accounts match "$_searchQuery".'
                          : 'Owner accounts created via registration will appear here.',
                      actionLabel: _searchQuery.isNotEmpty
                          ? 'Clear Search'
                          : null,
                      onAction: _searchQuery.isNotEmpty
                          ? () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            }
                          : null,
                    ),
                  )
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth >= 880) {
                        return _DesktopOwnersTable(
                          owners: visibleOwners,
                          initialsBuilder: _initialsFor,
                          onViewProperties: (owner) => context.go(
                            '/admin/boarding-houses?owner_id=${owner.id}',
                          ),
                        );
                      }
                      return _MobileOwnersList(
                        owners: visibleOwners,
                        initialsBuilder: _initialsFor,
                        onViewProperties: (owner) => context.go(
                          '/admin/boarding-houses?owner_id=${owner.id}',
                        ),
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

class _OwnersSurfaceBox extends StatelessWidget {
  const _OwnersSurfaceBox({required this.child});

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

class _OwnerPineAvatar extends StatelessWidget {
  const _OwnerPineAvatar({
    required this.initials,
    this.size = 36,
  });

  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.secondary.withValues(alpha: 0.55),
          width: 1.4,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          color: AppColors.scaffoldBackground,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.34,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

class _DesktopOwnersTable extends StatelessWidget {
  const _DesktopOwnersTable({
    required this.owners,
    required this.initialsBuilder,
    required this.onViewProperties,
  });

  final List<AdminOwnerSummary> owners;
  final String Function(AdminOwnerSummary owner) initialsBuilder;
  final ValueChanged<AdminOwnerSummary> onViewProperties;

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
          constraints: const BoxConstraints(minWidth: 960),
          child: DataTable(
            headingRowColor:
                const WidgetStatePropertyAll<Color>(AppColors.surfaceMuted),
            headingRowHeight: 46,
            dataRowMinHeight: 66,
            dataRowMaxHeight: 78,
            columnSpacing: 22,
            horizontalMargin: 20,
            dividerThickness: 1,
            columns: const <DataColumn>[
              DataColumn(label: Text('OWNER', style: _colHeaderStyle)),
              DataColumn(label: Text('EMAIL', style: _colHeaderStyle)),
              DataColumn(label: Text('PHONE', style: _colHeaderStyle)),
              DataColumn(label: Text('PROPERTIES', style: _colHeaderStyle)),
              DataColumn(label: Text('ROOMS', style: _colHeaderStyle)),
              DataColumn(label: Text('JOINED', style: _colHeaderStyle)),
              DataColumn(label: Text('ACTIONS', style: _colHeaderStyle)),
            ],
            rows: owners.map((owner) {
              return DataRow(
                cells: <DataCell>[
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        _OwnerPineAvatar(initials: initialsBuilder(owner)),
                        const SizedBox(width: 12),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              owner.fullName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                                fontSize: 13.6,
                              ),
                            ),
                            Text(
                              'ID #${owner.id}',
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
                  DataCell(
                    Text(
                      owner.email,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13.2,
                      ),
                    ),
                  ),
                  DataCell(
                    Text(
                      owner.phone ?? '—',
                      style: AppTypography.mono(
                        12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  DataCell(
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9.5,
                        vertical: 4.5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.22),
                        ),
                      ),
                      child: Text(
                        '${owner.boardingHousesCount} ${owner.boardingHousesCount == 1 ? 'property' : 'properties'}',
                        style: AppTypography.mono(
                          11.8,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ),
                  ),
                  DataCell(
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '${owner.roomsCount} rooms',
                          style: AppTypography.mono(
                            12.8,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (owner.availableRoomsCount > 0)
                          Text(
                            '${owner.availableRoomsCount} available',
                            style: AppTypography.mono(
                              11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.successDark,
                            ),
                          ),
                      ],
                    ),
                  ),
                  DataCell(
                    Text(
                      formatDate(owner.createdAt),
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12.8,
                      ),
                    ),
                  ),
                  DataCell(
                    OutlinedButton.icon(
                      onPressed: () => onViewProperties(owner),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        backgroundColor: AppColors.primaryLight.withValues(
                          alpha: 0.5,
                        ),
                        side: BorderSide(
                          color: AppColors.primary.withValues(alpha: 0.28),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      icon: const Icon(Icons.home_work_outlined, size: 15),
                      label: const Text(
                        'View Properties',
                        style: TextStyle(fontSize: 12.5),
                      ),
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

class _MobileOwnersList extends StatelessWidget {
  const _MobileOwnersList({
    required this.owners,
    required this.initialsBuilder,
    required this.onViewProperties,
  });

  final List<AdminOwnerSummary> owners;
  final String Function(AdminOwnerSummary owner) initialsBuilder;
  final ValueChanged<AdminOwnerSummary> onViewProperties;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: owners.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final owner = owners[index];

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
              Row(
                children: <Widget>[
                  _OwnerPineAvatar(initials: initialsBuilder(owner), size: 42),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          owner.fullName,
                          style: AppTypography.display(
                            16.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          owner.email,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  _OwnerStatTag(
                    icon: Icons.home_work_outlined,
                    label: '${owner.boardingHousesCount} BHs',
                    color: AppColors.primaryDark,
                    bg: AppColors.primaryLight,
                    mono: true,
                  ),
                  _OwnerStatTag(
                    icon: Icons.meeting_room_outlined,
                    label: '${owner.roomsCount} Rooms',
                    color: AppColors.secondaryDark,
                    bg: AppColors.secondaryLight,
                    mono: true,
                  ),
                  _OwnerStatTag(
                    icon: Icons.calendar_today_outlined,
                    label: formatDate(owner.createdAt),
                    color: AppColors.textSecondary,
                    bg: AppColors.surfaceMuted,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.phone_outlined,
                    size: 15,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    owner.phone ?? 'No phone listed',
                    style: owner.phone != null
                        ? AppTypography.mono(
                            12.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          )
                        : const TextStyle(
                            fontSize: 13,
                            color: AppColors.textMuted,
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => onViewProperties(owner),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    backgroundColor: AppColors.primaryLight.withValues(
                      alpha: 0.5,
                    ),
                    side: BorderSide(
                      color: AppColors.primary.withValues(alpha: 0.28),
                    ),
                  ),
                  icon: const Icon(Icons.home_work_outlined, size: 16),
                  label: const Text('View Properties'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _OwnerStatTag extends StatelessWidget {
  const _OwnerStatTag({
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
      padding: const EdgeInsets.symmetric(horizontal: 9.5, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: mono
                ? AppTypography.mono(
                    11.5,
                    fontWeight: FontWeight.w700,
                    color: color,
                  )
                : TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
          ),
        ],
      ),
    );
  }
}
