import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/models/models.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/widgets.dart';
import 'owner_repository.dart';

/// Owner Portal landing dashboard displaying executive KPI metrics,
/// architectural quick action tiles, portfolio overview, and recent properties.
class OwnerDashboardScreen extends ConsumerStatefulWidget {
  const OwnerDashboardScreen({super.key});

  @override
  ConsumerState<OwnerDashboardScreen> createState() =>
      _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends ConsumerState<OwnerDashboardScreen> {
  OwnerDashboardData? _dashboard;
  bool _isLoading = true;
  bool _isRefreshing = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard({bool refresh = false}) async {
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
      final data = await ref.read(ownerRepositoryProvider).getDashboard();
      if (!mounted) return;
      setState(() {
        _dashboard = data;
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

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    if (_isLoading && _dashboard == null) {
      return const LoadingView(message: 'Loading your owner dashboard...');
    }

    if (_error != null && _dashboard == null) {
      return ErrorStateView(
        title: 'Unable to load dashboard',
        error: _error,
        onRetry: _loadDashboard,
      );
    }

    final data = _dashboard!;
    final ownerName = (data.user?.fullName.trim().isNotEmpty == true)
        ? data.user!.fullName.trim()
        : (auth.user?.fullName.trim().isNotEmpty == true
            ? auth.user!.fullName.trim()
            : 'Property Owner');
    final ownerEmail = (data.user?.email.trim().isNotEmpty == true)
        ? data.user!.email.trim()
        : (auth.user?.email ?? '—');

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => _loadDashboard(refresh: true),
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
                _WelcomeBanner(
                  ownerName: ownerName,
                  isRefreshing: _isRefreshing,
                  onRefresh: () => _loadDashboard(refresh: true),
                  onAddBoardingHouse: () =>
                      context.go('/owner/boarding-houses/new'),
                ),
                const SizedBox(height: 22),

                // 4 Responsive Semantic KPI Cards
                _KpiGrid(
                  data: data,
                  onOpenBoardingHouses: () =>
                      context.go('/owner/boarding-houses'),
                ),
                const SizedBox(height: 22),

                // 2-Column Executive Grid: Quick Actions (Left) + Portfolio Overview (Right)
                LayoutBuilder(
                  builder: (context, constraints) {
                    final sideBySide = constraints.maxWidth >= 900;
                    final quickActionsCard = _QuickActionsCard(
                      onAddBh: () => context.go('/owner/boarding-houses/new'),
                      onMyBhs: () => context.go('/owner/boarding-houses'),
                      onInsights: () => context.go('/owner/pricing-insights'),
                      onPublicSite: () => context.go('/'),
                    );
                    final portfolioCard = _PortfolioOverviewCard(
                      data: data,
                      ownerName: ownerName,
                      ownerEmail: ownerEmail,
                    );

                    if (sideBySide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(flex: 6, child: quickActionsCard),
                          const SizedBox(width: 20),
                          Expanded(flex: 6, child: portfolioCard),
                        ],
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        quickActionsCard,
                        const SizedBox(height: 20),
                        portfolioCard,
                      ],
                    );
                  },
                ),
                const SizedBox(height: 22),

                // Recent Boarding Houses clean card list
                _RecentBoardingHousesCard(
                  houses: data.recentBoardingHouses,
                  onViewAll: () => context.go('/owner/boarding-houses'),
                  onAddNew: () => context.go('/owner/boarding-houses/new'),
                  onOpenRooms: (bhId) =>
                      context.go('/owner/boarding-houses/$bhId/rooms'),
                  onEditBh: (bhId) =>
                      context.go('/owner/boarding-houses/$bhId/edit'),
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

class _WelcomeBanner extends StatelessWidget {
  const _WelcomeBanner({
    required this.ownerName,
    required this.isRefreshing,
    required this.onRefresh,
    required this.onAddBoardingHouse,
  });

  final String ownerName;
  final bool isRefreshing;
  final VoidCallback onRefresh;
  final VoidCallback onAddBoardingHouse;

  @override
  Widget build(BuildContext context) {
    final compact = isMobile(context);

    return Container(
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
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 18 : 26,
            vertical: compact ? 18 : 24,
          ),
          child: Wrap(
            spacing: 18,
            runSpacing: 16,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 660),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Container(
                          width: 14,
                          height: 2,
                          decoration: BoxDecoration(
                            color: AppColors.secondary,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'OWNER WORKSPACE',
                          style: AppTypography.eyebrow(
                            color: AppColors.secondary,
                            size: 11,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    Text(
                      'Welcome back, $ownerName',
                      style: AppTypography.display(
                        compact ? 22 : 27,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Monitor room occupancy, keep your listings up to date, and align monthly rent with real-time AI market benchmarks.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                          ),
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
                    onPressed: isRefreshing ? null : onRefresh,
                    icon: isRefreshing
                        ? const SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primary,
                            ),
                          )
                        : const Icon(Icons.refresh_rounded, size: 17),
                    label: Text(isRefreshing ? 'Refreshing...' : 'Refresh'),
                  ),
                  GradientButton(
                    label: 'Add Boarding House',
                    icon: Icons.add_home_work_rounded,
                    height: 44,
                    onPressed: onAddBoardingHouse,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({
    required this.data,
    required this.onOpenBoardingHouses,
  });

  final OwnerDashboardData data;
  final VoidCallback onOpenBoardingHouses;

  @override
  Widget build(BuildContext context) {
    final cards = <Widget>[
      StatKpiCard(
        icon: Icons.home_work_outlined,
        label: 'Boarding Houses',
        value: '${data.totalBh}',
        accentColor: AppColors.primary,
        subtitle: 'Active listed properties',
        onTap: onOpenBoardingHouses,
      ),
      StatKpiCard(
        icon: Icons.meeting_room_outlined,
        label: 'Total Rooms',
        value: '${data.totalRooms}',
        accentColor: AppColors.info,
        subtitle: 'Across all properties',
      ),
      StatKpiCard(
        icon: Icons.check_circle_outline_rounded,
        label: 'Available Rooms',
        value: '${data.availableRooms}',
        accentColor: AppColors.success,
        subBadgeText: 'Ready to Rent',
        subBadgeColor: AppColors.successDark,
        subtitle: 'Visible to room seekers',
      ),
      StatKpiCard(
        icon: Icons.people_alt_outlined,
        label: 'Occupied Rooms',
        value: '${data.occupiedRooms}',
        accentColor: AppColors.secondary,
        subBadgeText: 'Rented Out',
        subBadgeColor: AppColors.secondaryDark,
        subtitle: '${formatPercent(data.occupancyRate, decimals: 0)} occupancy',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 16.0;
        final width = constraints.maxWidth;
        final columns = width >= 980 ? 4 : (width >= 560 ? 2 : 1);
        final cardWidth = (width - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map((card) => SizedBox(width: cardWidth, child: card))
              .toList(),
        );
      },
    );
  }
}

class _QuickActionsCard extends StatelessWidget {
  const _QuickActionsCard({
    required this.onAddBh,
    required this.onMyBhs,
    required this.onInsights,
    required this.onPublicSite,
  });

  final VoidCallback onAddBh;
  final VoidCallback onMyBhs;
  final VoidCallback onInsights;
  final VoidCallback onPublicSite;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.2),
                  ),
                ),
                child: const Icon(
                  Icons.bolt_rounded,
                  size: 19,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Quick Actions',
                      style: AppTypography.display(
                        18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Direct shortcuts to your core property workflows',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 14),
          _QuickActionTile(
            icon: Icons.add_home_work_outlined,
            accentColor: AppColors.primary,
            title: 'Add Boarding House',
            subtitle: 'Register a new property and pin map coordinates',
            onTap: onAddBh,
          ),
          const SizedBox(height: 10),
          _QuickActionTile(
            icon: Icons.apartment_rounded,
            accentColor: AppColors.info,
            title: 'My Boarding Houses',
            subtitle: 'Manage listings, room inventory, and photos',
            onTap: onMyBhs,
          ),
          const SizedBox(height: 10),
          _QuickActionTile(
            icon: Icons.auto_awesome_outlined,
            accentColor: AppColors.secondary,
            title: 'Pricing Insights',
            subtitle: 'Inspect AI rent benchmarks & 30-day local demand',
            onTap: onInsights,
          ),
          const SizedBox(height: 10),
          _QuickActionTile(
            icon: Icons.public_rounded,
            accentColor: AppColors.success,
            title: 'Browse Public Site',
            subtitle: 'Preview live seeker discovery and map pins',
            onTap: onPublicSite,
          ),
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatefulWidget {
  const _QuickActionTile({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  State<_QuickActionTile> createState() => _QuickActionTileState();
}

class _QuickActionTileState extends State<_QuickActionTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(11),
          splashColor: widget.accentColor.withValues(alpha: 0.08),
          hoverColor: Colors.transparent,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: _hovered
                  ? AppColors.surfaceElevated
                  : AppColors.surface,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: _hovered
                    ? AppColors.borderStrong
                    : AppColors.border,
              ),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: widget.accentColor.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: widget.accentColor.withValues(alpha: 0.22),
                    ),
                  ),
                  child: Icon(
                    widget.icon,
                    size: 19,
                    color: widget.accentColor,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        widget.title,
                        style: const TextStyle(
                          fontSize: 13.8,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        widget.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AnimatedSlide(
                  duration: const Duration(milliseconds: 160),
                  offset: _hovered ? const Offset(0.14, 0) : Offset.zero,
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    size: 17,
                    color: _hovered ? widget.accentColor : AppColors.textSubtle,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PortfolioOverviewCard extends StatelessWidget {
  const _PortfolioOverviewCard({
    required this.data,
    required this.ownerName,
    required this.ownerEmail,
  });

  final OwnerDashboardData data;
  final String ownerName;
  final String ownerEmail;

  @override
  Widget build(BuildContext context) {
    final occupancyProgress = (data.occupancyRate / 100.0).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.successLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.success.withValues(alpha: 0.24),
                  ),
                ),
                child: const Icon(
                  Icons.analytics_outlined,
                  size: 19,
                  color: AppColors.successDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Portfolio Overview',
                      style: AppTypography.display(
                        18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Average pricing, occupancy health, and owner profile',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 16),

          // Average Room Price architectural metric panel
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.2),
                    ),
                  ),
                  child: const Icon(
                    Icons.payments_outlined,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'AVERAGE ROOM PRICE',
                        style: AppTypography.eyebrow(
                          color: AppColors.textMuted,
                          size: 10.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (data.totalRooms > 0)
                        Text.rich(
                          TextSpan(
                            children: <InlineSpan>[
                              TextSpan(
                                text: formatPeso(data.avgPrice),
                                style: AppTypography.mono(
                                  26,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryDark,
                                  height: 1.1,
                                ),
                              ),
                              TextSpan(
                                text: ' / month',
                                style: AppTypography.mono(
                                  12.5,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Text(
                          'No rooms yet',
                          style: AppTypography.mono(
                            20,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Smooth Botanical Emerald Occupancy Rate Bar
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      'OCCUPANCY RATE',
                      style: AppTypography.eyebrow(
                        color: AppColors.textMuted,
                        size: 10.5,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8.5,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.successLight,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.success.withValues(alpha: 0.28),
                        ),
                      ),
                      child: Text(
                        formatPercent(data.occupancyRate, decimals: 1),
                        style: AppTypography.mono(
                          13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.successDark,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: TweenAnimationBuilder<double>(
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.easeOutCubic,
                    tween: Tween<double>(begin: 0, end: occupancyProgress),
                    builder: (context, value, _) {
                      return LinearProgressIndicator(
                        value: value,
                        minHeight: 8,
                        backgroundColor: AppColors.border,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.success,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 9),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        '${data.occupiedRooms} of ${data.totalRooms} rooms occupied',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                        '${data.availableRooms} open',
                        style: AppTypography.mono(
                          11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          const Divider(),
          const SizedBox(height: 14),

          _OverviewMetaRow(
            icon: Icons.person_outline_rounded,
            label: 'Owner Name',
            value: ownerName,
          ),
          const SizedBox(height: 10),
          _OverviewMetaRow(
            icon: Icons.email_outlined,
            label: 'Account Email',
            value: ownerEmail,
            useMono: true,
          ),
        ],
      ),
    );
  }
}

class _OverviewMetaRow extends StatelessWidget {
  const _OverviewMetaRow({
    required this.icon,
    required this.label,
    required this.value,
    this.useMono = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool useMono;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icon, size: 16, color: AppColors.textMuted),
        const SizedBox(width: 8),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: useMono
                ? AppTypography.mono(
                    12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  )
                : Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
          ),
        ),
      ],
    );
  }
}

class _RecentBoardingHousesCard extends StatelessWidget {
  const _RecentBoardingHousesCard({
    required this.houses,
    required this.onViewAll,
    required this.onAddNew,
    required this.onOpenRooms,
    required this.onEditBh,
  });

  final List<BoardingHouseModel> houses;
  final VoidCallback onViewAll;
  final VoidCallback onAddNew;
  final ValueChanged<int> onOpenRooms;
  final ValueChanged<int> onEditBh;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.secondaryLight,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.secondary.withValues(alpha: 0.25),
                      ),
                    ),
                    child: const Icon(
                      Icons.apartment_rounded,
                      size: 19,
                      color: AppColors.secondary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Recent Boarding Houses',
                          style: AppTypography.display(
                            18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'Direct access to your active properties and room inventories',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: onViewAll,
                icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                label: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 16),
          if (houses.isEmpty)
            EmptyStateView(
              compact: true,
              icon: Icons.home_work_outlined,
              title: 'No boarding houses yet',
              description:
                  'Add your first boarding house to start listing rooms and receiving AI pricing suggestions.',
              actionLabel: 'Add Boarding House',
              onAction: onAddNew,
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: houses.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final bh = houses[index];
                return _RecentPropertyRow(
                  bh: bh,
                  onManageRooms: () => onOpenRooms(bh.id),
                  onEdit: () => onEditBh(bh.id),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _RecentPropertyRow extends StatefulWidget {
  const _RecentPropertyRow({
    required this.bh,
    required this.onManageRooms,
    required this.onEdit,
  });

  final BoardingHouseModel bh;
  final VoidCallback onManageRooms;
  final VoidCallback onEdit;

  @override
  State<_RecentPropertyRow> createState() => _RecentPropertyRowState();
}

class _RecentPropertyRowState extends State<_RecentPropertyRow> {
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
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _hovered ? AppColors.surface : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _hovered ? AppColors.borderStrong : AppColors.border,
          ),
        ),
        child: Wrap(
          spacing: 14,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    bh.name,
                    style: AppTypography.display(
                      16.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          locationParts.isNotEmpty
                              ? locationParts.join(', ')
                              : 'Address not specified',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: <Widget>[
                      _MiniCountPill(
                        label:
                            '${bh.roomsCount} ${bh.roomsCount == 1 ? 'room' : 'rooms'}',
                        bg: AppColors.primaryLight,
                        fg: AppColors.primaryDark,
                        borderColor: AppColors.primary.withValues(alpha: 0.22),
                      ),
                      _MiniCountPill(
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
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                FilledButton.icon(
                  onPressed: widget.onManageRooms,
                  icon: const Icon(Icons.meeting_room_outlined, size: 16),
                  label: const Text('Manage Rooms'),
                ),
                OutlinedButton.icon(
                  onPressed: widget.onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniCountPill extends StatelessWidget {
  const _MiniCountPill({
    required this.label,
    required this.bg,
    required this.fg,
    required this.borderColor,
  });

  final String label;
  final Color bg;
  final Color fg;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        label,
        style: AppTypography.mono(
          11.5,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}
