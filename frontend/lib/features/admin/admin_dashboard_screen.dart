import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/models/models.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/widgets.dart';
import 'admin_repository.dart';

/// Platform-wide Admin Dashboard displaying an executive operations header,
/// 6 KPI cards, a dark obsidian-pine AI Intelligence Health panel,
/// and a 5-item quick actions grid.
class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  AdminDashboardData? _data;
  bool _isLoading = true;
  bool _isRefreshing = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard({bool isRefresh = false}) async {
    setState(() {
      if (isRefresh && _data != null) {
        _isRefreshing = true;
      } else {
        _isLoading = true;
      }
      _error = null;
    });

    try {
      final result = await ref.read(adminRepositoryProvider).getDashboard();
      if (!mounted) return;
      setState(() {
        _data = result;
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
    final user = ref.watch(authProvider).user;

    if (_isLoading && _data == null) {
      return const LoadingView(message: 'Loading platform overview...');
    }

    if (_error != null && _data == null) {
      return ErrorStateView(
        title: 'Unable to load Admin Dashboard',
        error: _error,
        onRetry: _loadDashboard,
      );
    }

    final stats = _data!;
    final availableShare = stats.totalRooms > 0
        ? (stats.availableRooms / stats.totalRooms) * 100.0
        : 0.0;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => _loadDashboard(isRefresh: true),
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
                // Executive Header Strip
                _ExecutiveHeaderStrip(
                  adminName: user?.fullName ?? 'Administrator',
                  isRefreshing: _isRefreshing,
                  onRefresh: () => _loadDashboard(isRefresh: true),
                  onAddProperty: () => context.go('/admin/boarding-houses/new'),
                ),

                if (_error != null && _data != null) ...<Widget>[
                  const SizedBox(height: 16),
                  _InlineRefreshErrorBanner(
                    error: _error!,
                    onRetry: () => _loadDashboard(isRefresh: true),
                  ),
                ],

                const SizedBox(height: 28),

                // Section Title: Platform Metrics
                Text(
                  'INVENTORY & OCCUPANCY',
                  style: AppTypography.eyebrow(color: AppColors.textMuted),
                ),
                const SizedBox(height: 4),
                Text(
                  'Platform Metrics',
                  style: AppTypography.display(21, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  'Real-time summary of boarding houses, room inventory, and registered owners.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textMuted,
                      ),
                ),
                const SizedBox(height: 16),

                // 6 Refined StatKpiCards
                LayoutBuilder(
                  builder: (context, constraints) {
                    const spacing = 16.0;
                    final width = constraints.maxWidth;
                    final columns = width >= 960
                        ? 3
                        : (width >= 560 ? 2 : 1);
                    final itemWidth =
                        (width - spacing * (columns - 1)) / columns;

                    final cards = <Widget>[
                      StatKpiCard(
                        icon: Icons.home_work_rounded,
                        label: 'Total Boarding Houses',
                        value: '${stats.totalBh}',
                        accentColor: AppColors.primary,
                        subtitle: 'Listed properties across all cities',
                        onTap: () => context.go('/admin/boarding-houses'),
                      ),
                      StatKpiCard(
                        icon: Icons.meeting_room_rounded,
                        label: 'Total Rooms',
                        value: '${stats.totalRooms}',
                        accentColor: AppColors.info,
                        subtitle: 'Active room units in database',
                        onTap: () => context.go('/admin/rooms'),
                      ),
                      StatKpiCard(
                        icon: Icons.check_circle_outline_rounded,
                        label: 'Available Rooms',
                        value: '${stats.availableRooms}',
                        accentColor: AppColors.success,
                        subBadgeText:
                            '${formatPercent(availableShare)} open',
                        subBadgeColor: AppColors.successDark,
                        subtitle: 'Ready for seeker booking',
                        onTap: () => context.go('/admin/rooms'),
                      ),
                      StatKpiCard(
                        icon: Icons.bed_rounded,
                        label: 'Occupied Rooms',
                        value: '${stats.occupiedRooms}',
                        accentColor: AppColors.danger,
                        subtitle: 'Currently occupied units',
                        onTap: () => context.go('/admin/rooms'),
                      ),
                      StatKpiCard(
                        icon: Icons.people_alt_rounded,
                        label: 'Total Owners',
                        value: '${stats.totalOwners}',
                        accentColor: AppColors.secondary,
                        subtitle: 'Registered boarding house owners',
                        onTap: () => context.go('/admin/owners'),
                      ),
                      StatKpiCard(
                        icon: Icons.pie_chart_rounded,
                        label: 'Occupancy Rate',
                        value: formatPercent(stats.occupancyRate, decimals: 1),
                        accentColor: AppColors.warning,
                        subBadgeText: stats.occupancyRate >= 70
                            ? 'High Demand'
                            : (stats.occupancyRate >= 40
                                ? 'Steady'
                                : 'Open Supply'),
                        subBadgeColor: stats.occupancyRate >= 70
                            ? AppColors.successDark
                            : AppColors.warningDark,
                        subtitle:
                            '${stats.occupiedRooms} of ${stats.totalRooms} rooms filled',
                      ),
                    ];

                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: cards
                          .map((card) => SizedBox(width: itemWidth, child: card))
                          .toList(),
                    );
                  },
                ),

                const SizedBox(height: 28),

                // Dark Obsidian-Pine AI Intelligence Health Panel
                _AiIntelligenceHealthPanel(
                  trainedCities: stats.trainedCities,
                  totalTrainingSamples: stats.totalTrainingSamples,
                  totalSearches: stats.totalSearches,
                  onOpenConsole: () => context.go('/admin/ai-models'),
                ),

                const SizedBox(height: 28),

                // Quick Actions Header
                Text(
                  'OPERATIONAL WORKFLOWS',
                  style: AppTypography.eyebrow(color: AppColors.textMuted),
                ),
                const SizedBox(height: 4),
                Text(
                  'Quick Actions',
                  style: AppTypography.display(21, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  'Jump directly into key administrative workflows.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textMuted,
                      ),
                ),
                const SizedBox(height: 16),

                // 5-Item Quick Actions Grid
                LayoutBuilder(
                  builder: (context, constraints) {
                    const spacing = 14.0;
                    final width = constraints.maxWidth;
                    final columns = width >= 1020
                        ? 5
                        : (width >= 720 ? 3 : (width >= 480 ? 2 : 1));
                    final itemWidth =
                        (width - spacing * (columns - 1)) / columns;

                    final actions = <_QuickActionData>[
                      const _QuickActionData(
                        index: '01',
                        title: 'Manage Boarding Houses',
                        subtitle: 'Browse, filter, edit & assign owners',
                        icon: Icons.home_work_outlined,
                        color: AppColors.primary,
                        route: '/admin/boarding-houses',
                      ),
                      const _QuickActionData(
                        index: '02',
                        title: 'Add New Boarding House',
                        subtitle: 'Register property & pin map location',
                        icon: Icons.add_business_outlined,
                        color: AppColors.success,
                        route: '/admin/boarding-houses/new',
                      ),
                      const _QuickActionData(
                        index: '03',
                        title: 'Manage All Rooms',
                        subtitle: 'Audit pricing, photos, and availability',
                        icon: Icons.meeting_room_outlined,
                        color: AppColors.info,
                        route: '/admin/rooms',
                      ),
                      const _QuickActionData(
                        index: '04',
                        title: 'View Owners',
                        subtitle: 'Inspect owner accounts & portfolios',
                        icon: Icons.people_outline_rounded,
                        color: AppColors.secondary,
                        route: '/admin/owners',
                      ),
                      const _QuickActionData(
                        index: '05',
                        title: 'Train AI Models',
                        subtitle: 'Run SGD pricing & tier retraining',
                        icon: Icons.psychology_outlined,
                        color: AppColors.warning,
                        route: '/admin/ai-models',
                      ),
                    ];

                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: actions
                          .map(
                            (action) => SizedBox(
                              width: itemWidth,
                              child: _QuickActionCard(
                                data: action,
                                onTap: () => context.go(action.route),
                              ),
                            ),
                          )
                          .toList(),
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

class _ExecutiveHeaderStrip extends StatelessWidget {
  const _ExecutiveHeaderStrip({
    required this.adminName,
    required this.isRefreshing,
    required this.onRefresh,
    required this.onAddProperty,
  });

  final String adminName;
  final bool isRefreshing;
  final VoidCallback onRefresh;
  final VoidCallback onAddProperty;

  @override
  Widget build(BuildContext context) {
    final mobile = isMobile(context);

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
          Container(
            height: 3,
            color: AppColors.primary,
          ),
          Padding(
            padding: EdgeInsets.all(mobile ? 18 : 24),
            child: Wrap(
              spacing: 18,
              runSpacing: 16,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Container(
                            width: 18,
                            height: 2,
                            color: AppColors.secondary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'PLATFORM OPERATIONS',
                            style: AppTypography.eyebrow(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Welcome back, $adminName',
                        style: AppTypography.display(
                          mobile ? 22 : 26,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Monitor platform-wide boarding houses, oversee room inventory, '
                        'audit owner portfolios, and calibrate city-level AI pricing models.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13.8,
                          height: 1.5,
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
                      icon: Icons.add_business_rounded,
                      onPressed: onAddProperty,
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
}

class _AiIntelligenceHealthPanel extends StatelessWidget {
  const _AiIntelligenceHealthPanel({
    required this.trainedCities,
    required this.totalTrainingSamples,
    required this.totalSearches,
    required this.onOpenConsole,
  });

  final int trainedCities;
  final int totalTrainingSamples;
  final int totalSearches;
  final VoidCallback onOpenConsole;

  static const Color _ivoryText = AppColors.scaffoldBackground;
  static const Color _mutedText = Color(0xFF9FB4B5);
  static const Color _terracottaSoft = Color(0xFFE39476);

  @override
  Widget build(BuildContext context) {
    final mobile = isMobile(context);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.darkSurfaceDeep),
        boxShadow: AppShadows.elevated,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Subtle terracotta executive top hairline
          Container(
            height: 2.5,
            color: AppColors.secondary,
          ),
          Padding(
            padding: EdgeInsets.all(mobile ? 18 : 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Wrap(
                  spacing: 16,
                  runSpacing: 14,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.pineTint,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.12),
                            ),
                          ),
                          child: const Icon(
                            Icons.psychology_rounded,
                            color: _terracottaSoft,
                            size: 23,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'AI PRICING TELEMETRY',
                                style: AppTypography.eyebrow(
                                  color: _terracottaSoft,
                                  size: 10.5,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'AI Intelligence Health',
                                style: AppTypography.display(
                                  mobile ? 19 : 22,
                                  fontWeight: FontWeight.w600,
                                  color: _ivoryText,
                                ),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Live training signals powering tiered & city SGD pricing models',
                                style: TextStyle(
                                  color: _mutedText,
                                  fontSize: 12.8,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    GradientButton(
                      label: 'Open AI Model Console',
                      icon: Icons.auto_awesome_rounded,
                      gradient: AppGradients.amberGradient,
                      onPressed: onOpenConsole,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Divider(
                  height: 1,
                  color: Colors.white.withValues(alpha: 0.09),
                ),
                const SizedBox(height: 20),
                LayoutBuilder(
                  builder: (context, constraints) {
                    const spacing = 14.0;
                    final width = constraints.maxWidth;
                    final columns = width >= 680 ? 3 : 1;
                    final itemWidth =
                        (width - spacing * (columns - 1)) / columns;

                    final tiles = <Widget>[
                      _DarkTelemetryMetric(
                        icon: Icons.location_city_rounded,
                        label: 'Trained Cities',
                        value: '$trainedCities',
                        caption: 'Cities with active ML regression weights',
                      ),
                      _DarkTelemetryMetric(
                        icon: Icons.dataset_rounded,
                        label: 'Training Samples',
                        value: '$totalTrainingSamples',
                        caption: 'Logged click interactions in training_data',
                      ),
                      _DarkTelemetryMetric(
                        icon: Icons.manage_search_rounded,
                        label: 'Seeker Searches',
                        value: '$totalSearches',
                        caption: 'Recorded demand queries in search_logs',
                      ),
                    ];

                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: tiles
                          .map(
                            (tile) => SizedBox(width: itemWidth, child: tile),
                          )
                          .toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DarkTelemetryMetric extends StatelessWidget {
  const _DarkTelemetryMetric({
    required this.icon,
    required this.label,
    required this.value,
    required this.caption,
  });

  final IconData icon;
  final String label;
  final String value;
  final String caption;

  static const Color _ivoryText = AppColors.scaffoldBackground;
  static const Color _mutedText = Color(0xFF9FB4B5);
  static const Color _terracottaSoft = Color(0xFFE39476);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.darkSurfaceDeep,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.pineTint,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
            child: Icon(icon, size: 19, color: _terracottaSoft),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  value,
                  style: AppTypography.mono(
                    26,
                    fontWeight: FontWeight.w700,
                    color: _ivoryText,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: const TextStyle(
                    color: _ivoryText,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  caption,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _mutedText,
                    fontSize: 11.5,
                    height: 1.35,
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

class _QuickActionData {
  const _QuickActionData({
    required this.index,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.route,
  });

  final String index;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String route;
}

class _QuickActionCard extends StatefulWidget {
  const _QuickActionCard({
    required this.data,
    required this.onTap,
  });

  final _QuickActionData data;
  final VoidCallback onTap;

  @override
  State<_QuickActionCard> createState() => _QuickActionCardState();
}

class _QuickActionCardState extends State<_QuickActionCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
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
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(14),
            hoverColor: Colors.transparent,
            splashColor: widget.data.color.withValues(alpha: 0.06),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: widget.data.color.withValues(alpha: 0.09),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: widget.data.color.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Icon(
                          widget.data.icon,
                          size: 19,
                          color: widget.data.color,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        widget.data.index,
                        style: AppTypography.mono(
                          11,
                          fontWeight: FontWeight.w600,
                          color: _hovered
                              ? widget.data.color
                              : AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 15,
                        color: _hovered
                            ? widget.data.color
                            : AppColors.textMuted,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    widget.data.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13.8,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.data.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InlineRefreshErrorBanner extends StatelessWidget {
  const _InlineRefreshErrorBanner({
    required this.error,
    required this.onRetry,
  });

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.dangerLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.warning_amber_rounded,
            size: 18,
            color: AppColors.dangerDark,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Could not refresh latest dashboard stats: $error',
              style: const TextStyle(
                color: AppColors.dangerDark,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
