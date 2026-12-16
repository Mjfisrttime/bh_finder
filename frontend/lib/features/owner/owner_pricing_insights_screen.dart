import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/models.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/widgets.dart';
import 'owner_repository.dart';

/// Displays per-room AI pricing recommendations, semantic left-rail status cards,
/// city-level 30-day amenity demand bars, and City AI Model Health telemetry.
class OwnerPricingInsightsScreen extends ConsumerStatefulWidget {
  const OwnerPricingInsightsScreen({super.key});

  @override
  ConsumerState<OwnerPricingInsightsScreen> createState() =>
      _OwnerPricingInsightsScreenState();
}

class _OwnerPricingInsightsScreenState
    extends ConsumerState<OwnerPricingInsightsScreen> {
  PricingInsightsResponse? _insights;
  bool _isLoading = true;
  bool _isRefreshing = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _loadInsights();
  }

  Future<void> _loadInsights({bool refresh = false}) async {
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
      final response = await ref
          .read(ownerRepositoryProvider)
          .getPricingInsights();
      if (!mounted) return;
      setState(() {
        _insights = response;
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

  CityMarketAnalysis? _findCityAnalysis(
    Map<String, CityMarketAnalysis> analyses,
    String city,
  ) {
    final direct = analyses[city];
    if (direct != null) return direct;
    final target = city.trim().toLowerCase();
    for (final entry in analyses.entries) {
      if (entry.key.trim().toLowerCase() == target) {
        return entry.value;
      }
    }
    return null;
  }

  Future<void> _copyRecommendedPrice(double price) async {
    final formatted = formatPeso(price);
    await Clipboard.setData(ClipboardData(text: formatted));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.primaryDark,
        content: Text('Copied $formatted to clipboard.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _insights == null) {
      return const LoadingView(
        message: 'Generating AI pricing insights across your rooms...',
      );
    }

    if (_error != null && _insights == null) {
      return ErrorStateView(
        title: 'Unable to load AI Pricing Insights',
        error: _error,
        onRetry: _loadInsights,
      );
    }

    final data = _insights!;
    final allRooms = data.boardingHouses.expand((bh) => bh.rooms).toList();
    final optimalCount = allRooms.where((r) => r.isOptimal).length;
    final highCount = allRooms.where((r) => r.isHigh).length;
    final lowCount = allRooms.where((r) => r.isLow).length;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => _loadInsights(refresh: true),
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
                // Executive Header + Portfolio Pricing Summary Strip
                _InsightsHeaderCard(
                  totalRooms: allRooms.length,
                  optimalCount: optimalCount,
                  highCount: highCount,
                  lowCount: lowCount,
                  isRefreshing: _isRefreshing,
                  onRefresh: () => _loadInsights(refresh: true),
                ),

                // City AI Model Health Panel
                if (data.modelStatus.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 20),
                  _CityModelHealthSection(modelStatus: data.modelStatus),
                ],

                const SizedBox(height: 24),

                // Boarding House Sections or Empty State
                if (data.boardingHouses.isEmpty)
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                      boxShadow: AppShadows.card,
                    ),
                    child: EmptyStateView(
                      icon: Icons.auto_awesome_outlined,
                      title: 'No boarding houses to analyze yet',
                      description:
                          'Add a boarding house and list at least one room to unlock personalized AI pricing insights and local seeker demand metrics.',
                      actionLabel: 'Add Boarding House',
                      onAction: () => context.go('/owner/boarding-houses/new'),
                    ),
                  )
                else
                  ...data.boardingHouses.map((group) {
                    final cityAnalysis = _findCityAnalysis(
                      data.citiesAnalysis,
                      group.city,
                    );
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 26),
                      child: _BoardingHouseInsightsSection(
                        group: group,
                        cityAnalysis: cityAnalysis,
                        onManageRooms: () => context.go(
                          '/owner/boarding-houses/${group.id}/rooms',
                        ),
                        onAddRoom: () => context.go(
                          '/owner/boarding-houses/${group.id}/rooms/new',
                        ),
                        onEditRoom: (roomId) =>
                            context.go('/owner/rooms/$roomId/edit'),
                        onCopyPrice: _copyRecommendedPrice,
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InsightsHeaderCard extends StatelessWidget {
  const _InsightsHeaderCard({
    required this.totalRooms,
    required this.optimalCount,
    required this.highCount,
    required this.lowCount,
    required this.isRefreshing,
    required this.onRefresh,
  });

  final int totalRooms;
  final int optimalCount;
  final int highCount;
  final int lowCount;
  final bool isRefreshing;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final compact = isMobile(context);
    final attentionCount = highCount + lowCount;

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
                    constraints: const BoxConstraints(maxWidth: 680),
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
                              'PRICING INTELLIGENCE',
                              style: AppTypography.eyebrow(
                                color: AppColors.secondary,
                                size: 11,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'AI Pricing Insights',
                          style: AppTypography.display(
                            compact ? 22 : 26,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Compare active room rates against tiered machine-learning predictions, city market ranges, and 30-day local seeker amenity demand.',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                        ),
                      ],
                    ),
                  ),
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
                    label: Text(
                      isRefreshing ? 'Refreshing...' : 'Refresh Insights',
                    ),
                  ),
                ],
              ),
              if (totalRooms > 0) ...<Widget>[
                const SizedBox(height: 18),
                const Divider(),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: <Widget>[
                    _SummaryMetricPill(
                      count: '$totalRooms',
                      label: 'Rooms Analyzed',
                      dotColor: AppColors.primary,
                      bg: AppColors.primaryLight,
                      fg: AppColors.primaryDark,
                      borderColor: AppColors.primary.withValues(alpha: 0.22),
                    ),
                    _SummaryMetricPill(
                      count: '$optimalCount',
                      label: 'Optimal',
                      dotColor: AppColors.success,
                      bg: AppColors.successLight,
                      fg: AppColors.successDark,
                      borderColor: AppColors.success.withValues(alpha: 0.28),
                    ),
                    _SummaryMetricPill(
                      count: '$attentionCount',
                      label: 'Needs Attention',
                      dotColor: attentionCount > 0
                          ? AppColors.secondary
                          : AppColors.textSubtle,
                      bg: attentionCount > 0
                          ? AppColors.secondaryLight
                          : AppColors.surfaceMuted,
                      fg: attentionCount > 0
                          ? AppColors.secondaryDark
                          : AppColors.textMuted,
                      borderColor: attentionCount > 0
                          ? AppColors.secondary.withValues(alpha: 0.28)
                          : AppColors.border,
                    ),
                    if (highCount > 0)
                      _SummaryMetricPill(
                        count: '$highCount',
                        label: 'Above Market',
                        dotColor: AppColors.danger,
                        bg: AppColors.dangerLight,
                        fg: AppColors.dangerDark,
                        borderColor: AppColors.danger.withValues(alpha: 0.26),
                      ),
                    if (lowCount > 0)
                      _SummaryMetricPill(
                        count: '$lowCount',
                        label: 'Below Market',
                        dotColor: AppColors.warning,
                        bg: AppColors.warningLight,
                        fg: AppColors.warningDark,
                        borderColor: AppColors.warning.withValues(alpha: 0.28),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryMetricPill extends StatelessWidget {
  const _SummaryMetricPill({
    required this.count,
    required this.label,
    required this.dotColor,
    required this.bg,
    required this.fg,
    required this.borderColor,
  });

  final String count;
  final String label;
  final Color dotColor;
  final Color bg;
  final Color fg;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          Text(
            count,
            style: AppTypography.mono(
              13,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _CityModelHealthSection extends StatelessWidget {
  const _CityModelHealthSection({required this.modelStatus});

  final Map<String, CityModelStatus> modelStatus;

  @override
  Widget build(BuildContext context) {
    final entries = modelStatus.entries.toList();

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
                  color: AppColors.infoLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.info.withValues(alpha: 0.24),
                  ),
                ),
                child: const Icon(
                  Icons.psychology_outlined,
                  color: AppColors.info,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'City AI Model Health',
                      style: AppTypography.display(
                        18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Training sample coverage across City (Legacy) and Tiered (BASIC / STANDARD / PREMIUM) regression models',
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
          LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 14.0;
              final cols =
                  constraints.maxWidth >= 900 && entries.length > 1 ? 2 : 1;
              final cardWidth =
                  (constraints.maxWidth - spacing * (cols - 1)) / cols;

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: entries.map((entry) {
                  return SizedBox(
                    width: cardWidth,
                    child: _CityModelHealthTile(status: entry.value),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CityModelHealthTile extends StatelessWidget {
  const _CityModelHealthTile({required this.status});

  final CityModelStatus status;

  @override
  Widget build(BuildContext context) {
    final legacyTrained = status.legacyModel?.isTrained ?? false;
    final legacySamples = legacyTrained
        ? (status.legacyModel?.trainingSamples ?? status.totalSamples)
        : status.totalSamples;

    return Container(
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
            children: <Widget>[
              const Icon(
                Icons.location_city_rounded,
                size: 16.5,
                color: AppColors.primary,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  status.city.isNotEmpty ? status.city : 'City Model',
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 3.5,
                ),
                decoration: BoxDecoration(
                  color: status.isTrained
                      ? AppColors.successLight
                      : AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: status.isTrained
                        ? AppColors.success.withValues(alpha: 0.28)
                        : AppColors.borderStrong,
                  ),
                ),
                child: Text(
                  status.isTrained ? 'AI Trained' : 'Market Fallback',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: status.isTrained
                        ? AppColors.successDark
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              _ModelBadgeChip(
                label: 'Legacy',
                samples: legacySamples,
                isTrained: legacyTrained,
              ),
              ...const <String>['LOW', 'MID', 'HIGH'].map((tier) {
                final model = status.tieredModels[tier];
                final trained = model?.isTrained ?? false;
                final samples = trained
                    ? (model?.trainingSamples ??
                        status.tierSampleCounts[tier] ??
                        0)
                    : (status.tierSampleCounts[tier] ?? 0);
                return _ModelBadgeChip(
                  label: tier,
                  samples: samples,
                  isTrained: trained,
                );
              }),
            ],
          ),
          if (status.lastTrained != null &&
              status.lastTrained!.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              'Last trained: ${formatDate(status.lastTrained, includeTime: true)}',
              style: AppTypography.mono(
                11,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ModelBadgeChip extends StatelessWidget {
  const _ModelBadgeChip({
    required this.label,
    required this.samples,
    required this.isTrained,
  });

  final String label;
  final int samples;
  final bool isTrained;

  @override
  Widget build(BuildContext context) {
    final dotColor = isTrained ? AppColors.success : AppColors.textSubtle;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: isTrained ? AppColors.successLight.withValues(alpha: 0.45) : AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isTrained
              ? AppColors.success.withValues(alpha: 0.3)
              : AppColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 6.5,
            height: 6.5,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$label: $samples',
            style: AppTypography.mono(
              11.5,
              fontWeight: FontWeight.w600,
              color: isTrained ? AppColors.successDark : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _BoardingHouseInsightsSection extends StatelessWidget {
  const _BoardingHouseInsightsSection({
    required this.group,
    required this.cityAnalysis,
    required this.onManageRooms,
    required this.onAddRoom,
    required this.onEditRoom,
    required this.onCopyPrice,
  });

  final BoardingHousePricingGroup group;
  final CityMarketAnalysis? cityAnalysis;
  final VoidCallback onManageRooms;
  final VoidCallback onAddRoom;
  final ValueChanged<int> onEditRoom;
  final ValueChanged<double> onCopyPrice;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Boarding House Section Header
        Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 38,
                  height: 38,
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
                    size: 19,
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        group.name,
                        style: AppTypography.display(
                          20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${group.city}${group.address.isNotEmpty ? ' • ${group.address}' : ''}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            OutlinedButton.icon(
              onPressed: onManageRooms,
              icon: const Icon(Icons.meeting_room_outlined, size: 17),
              label: Text('Manage Rooms (${group.rooms.length})'),
            ),
          ],
        ),
        const SizedBox(height: 14),

        if (group.rooms.isEmpty)
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
              boxShadow: AppShadows.card,
            ),
            child: EmptyStateView(
              compact: true,
              icon: Icons.bed_outlined,
              title: 'No rooms yet in ${group.name}',
              description:
                  'Add rooms to see AI price recommendations and local market comparisons.',
              actionLabel: 'Add New Room',
              onAction: onAddRoom,
            ),
          )
        else
          ...group.rooms.map((room) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _RoomInsightCard(
                bhName: group.name,
                city: group.city,
                room: room,
                cityAnalysis: cityAnalysis,
                onEditRoom: () => onEditRoom(room.id),
                onCopyPrice: () => onCopyPrice(room.recommendedPrice),
              ),
            );
          }),
      ],
    );
  }
}

class _RoomInsightCard extends StatelessWidget {
  const _RoomInsightCard({
    required this.bhName,
    required this.city,
    required this.room,
    required this.cityAnalysis,
    required this.onEditRoom,
    required this.onCopyPrice,
  });

  final String bhName;
  final String city;
  final RoomPricingInsight room;
  final CityMarketAnalysis? cityAnalysis;
  final VoidCallback onEditRoom;
  final VoidCallback onCopyPrice;

  Color get _railColor {
    if (room.isHigh) return AppColors.danger;
    if (room.isLow) return AppColors.warning;
    if (room.isOptimal) return AppColors.success;
    return AppColors.borderStrong;
  }

  ({String text, Color bg, Color fg, Color border, IconData icon})
      _adjustmentMeta() {
    if (room.isOptimal) {
      return (
        text: 'Optimal pricing',
        bg: AppColors.successLight,
        fg: AppColors.successDark,
        border: AppColors.success.withValues(alpha: 0.28),
        icon: Icons.check_circle_outline_rounded,
      );
    }
    if (room.isUnknown) {
      return (
        text: 'Pricing benchmark unavailable',
        bg: AppColors.surfaceMuted,
        fg: AppColors.textSecondary,
        border: AppColors.border,
        icon: Icons.help_outline_rounded,
      );
    }
    final deltaFormatted = formatPeso(room.priceDiff.abs());
    if (room.isHigh) {
      return (
        text:
            'Consider lowering by $deltaFormatted (+${room.priceDiffPercent.abs().toStringAsFixed(0)}%)',
        bg: AppColors.dangerLight,
        fg: AppColors.dangerDark,
        border: AppColors.danger.withValues(alpha: 0.26),
        icon: Icons.trending_down_rounded,
      );
    }
    return (
      text:
          'Room for +$deltaFormatted (-${room.priceDiffPercent.abs().toStringAsFixed(0)}%)',
      bg: AppColors.warningLight,
      fg: AppColors.warningDark,
      border: AppColors.warning.withValues(alpha: 0.28),
      icon: Icons.trending_up_rounded,
    );
  }

  ({String label, Color bg, Color fg, Color border}) _confidenceMeta() {
    final raw = room.confidence.trim();
    final numeric = double.tryParse(raw.replaceAll('%', ''));
    if (numeric != null) {
      final pct = numeric.round().clamp(0, 100);
      if (pct >= 75) {
        return (
          label: '$pct% Confidence',
          bg: AppColors.successLight,
          fg: AppColors.successDark,
          border: AppColors.success.withValues(alpha: 0.28),
        );
      }
      if (pct >= 45) {
        return (
          label: '$pct% Confidence',
          bg: AppColors.warningLight,
          fg: AppColors.warningDark,
          border: AppColors.warning.withValues(alpha: 0.28),
        );
      }
      return (
        label: '$pct% Confidence',
        bg: AppColors.dangerLight,
        fg: AppColors.dangerDark,
        border: AppColors.danger.withValues(alpha: 0.26),
      );
    }
    switch (raw.toLowerCase()) {
      case 'high':
        return (
          label: 'High Confidence',
          bg: AppColors.successLight,
          fg: AppColors.successDark,
          border: AppColors.success.withValues(alpha: 0.28),
        );
      case 'low':
        return (
          label: 'Low Confidence',
          bg: AppColors.dangerLight,
          fg: AppColors.dangerDark,
          border: AppColors.danger.withValues(alpha: 0.26),
        );
      case 'medium':
      default:
        return (
          label: 'Medium Confidence',
          bg: AppColors.warningLight,
          fg: AppColors.warningDark,
          border: AppColors.warning.withValues(alpha: 0.28),
        );
    }
  }

  String _methodLabel() {
    final method = room.method.trim().toLowerCase();
    switch (method) {
      case 'ml_tiered':
        return 'Tiered AI';
      case 'ml_legacy':
        return 'City AI';
      case 'tier_avg':
        return 'Tier Market Avg';
      case 'city_avg':
        return 'City Avg';
      case 'search_logs':
        return 'Seeker Demand Avg';
      case 'baseline':
        return 'Baseline Estimate';
    }
    final combined = '${room.mode} $method'.toLowerCase();
    if (combined.contains('tiered')) return 'Tiered AI';
    if (combined.contains('legacy') || combined.contains('city_ai')) {
      return 'City AI';
    }
    if (combined.contains('tier_market') || combined.contains('tier_avg')) {
      return 'Tier Market Avg';
    }
    if (combined.contains('search_log')) return 'Seeker Demand Avg';
    if (combined.contains('baseline')) return 'Baseline Estimate';
    if (combined.contains('city_avg') ||
        combined.contains('city_market') ||
        combined.contains('market') ||
        combined.contains('fallback')) {
      return 'City Avg';
    }
    if (room.method.trim().isNotEmpty) return room.method.trim();
    return 'City Avg';
  }

  @override
  Widget build(BuildContext context) {
    final adj = _adjustmentMeta();
    final conf = _confidenceMeta();
    final personWord = room.capacity == 1 ? 'person' : 'persons';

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
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: _railColor, width: 3),
            ),
          ),
          padding: EdgeInsets.all(isMobile(context) ? 16 : 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Card Header: Fraunces room title + Tier & Mono Confidence badges
              Wrap(
                spacing: 12,
                runSpacing: 10,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '$bhName — Room #${room.roomNumber}',
                        style: AppTypography.display(
                          18,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            '$city • ${room.capacity} $personWord',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          RoomStatusBadge(status: room.status, compact: true),
                        ],
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      TierBadge(tier: room.tier, tierLabel: room.tierLabel),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9.5,
                          vertical: 4.5,
                        ),
                        decoration: BoxDecoration(
                          color: conf.bg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: conf.border),
                        ),
                        child: Text(
                          conf.label,
                          style: AppTypography.mono(
                            11.2,
                            fontWeight: FontWeight.w700,
                            color: conf.fg,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 16),

              // 3-Column Price Comparison Strip (all in AppTypography.mono)
              LayoutBuilder(
                builder: (context, constraints) {
                  const spacing = 12.0;
                  final cols = constraints.maxWidth >= 620 ? 3 : 1;
                  final tileWidth =
                      (constraints.maxWidth - spacing * (cols - 1)) / cols;

                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: <Widget>[
                      SizedBox(
                        width: tileWidth,
                        child: _PriceComparisonTile(
                          label: 'YOUR CURRENT',
                          value: formatPeso(room.currentPrice),
                          subtitle: 'Active listing rent',
                          valueColor: AppColors.textPrimary,
                        ),
                      ),
                      SizedBox(
                        width: tileWidth,
                        child: _PriceComparisonTile(
                          label: 'AI RECOMMENDED',
                          value: formatPeso(room.recommendedPrice),
                          subtitle:
                              '${_methodLabel()} (${room.samples} samples)',
                          highlighted: true,
                          valueColor: AppColors.primaryDark,
                        ),
                      ),
                      SizedBox(
                        width: tileWidth,
                        child: _PriceComparisonTile(
                          label: 'MARKET RANGE',
                          value:
                              '${formatPeso(room.minPrice)} – ${formatPeso(room.maxPrice)}',
                          subtitle: 'Competitive target band',
                          valueColor: AppColors.secondaryDark,
                        ),
                      ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 14),

              // Crisp Price Adjustment Banner
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7.5,
                  ),
                  decoration: BoxDecoration(
                    color: adj.bg,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: adj.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(adj.icon, size: 16.5, color: adj.fg),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          adj.text,
                          style: TextStyle(
                            color: adj.fg,
                            fontSize: 12.8,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const <FontFeature>[
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Room Amenities via shared AmenityChipList
              AmenityChipList(
                hasWifi: room.hasWifi,
                hasAc: room.hasAc,
                hasBathroom: room.hasBathroom,
                hasKitchen: room.hasKitchen,
                hasParking: room.hasParking,
              ),

              // Market Data for {city} Panel
              if (cityAnalysis != null) ...<Widget>[
                const SizedBox(height: 18),
                _CityMarketDataPanel(city: city, analysis: cityAnalysis!),
              ],

              const SizedBox(height: 18),
              const Divider(),
              const SizedBox(height: 12),

              // Actions: Copy Price & Edit Room
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.end,
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: onCopyPrice,
                    icon: const Icon(Icons.copy_rounded, size: 16.5),
                    label: Text(
                      'Copy Price (${formatPeso(room.recommendedPrice)})',
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: onEditRoom,
                    icon: const Icon(Icons.edit_outlined, size: 16.5),
                    label: const Text('Edit Room'),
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

class _PriceComparisonTile extends StatelessWidget {
  const _PriceComparisonTile({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.valueColor,
    this.highlighted = false,
  });

  final String label;
  final String value;
  final String subtitle;
  final Color valueColor;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      decoration: BoxDecoration(
        color: highlighted
            ? AppColors.primaryLight.withValues(alpha: 0.6)
            : AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: highlighted
              ? AppColors.primary.withValues(alpha: 0.3)
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Text(
            label,
            style: AppTypography.eyebrow(
              color: highlighted ? AppColors.primary : AppColors.textMuted,
              size: 10.5,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            value,
            textAlign: TextAlign.center,
            style: AppTypography.mono(
              19.5,
              fontWeight: FontWeight.w700,
              color: valueColor,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _CityMarketDataPanel extends StatelessWidget {
  const _CityMarketDataPanel({
    required this.city,
    required this.analysis,
  });

  final String city;
  final CityMarketAnalysis analysis;

  double _demandFor(List<String> keys) {
    for (final item in analysis.amenityDemand) {
      final k = item.key.trim().toLowerCase();
      final n = item.name.trim().toLowerCase();
      for (final candidate in keys) {
        if (k == candidate || k.contains(candidate) || n.contains(candidate)) {
          return item.percentage.clamp(0.0, 100.0);
        }
      }
    }
    return 0.0;
  }

  @override
  Widget build(BuildContext context) {
    final demandBars = <({String label, IconData icon, double pct})>[
      (
        label: 'WiFi',
        icon: Icons.wifi_rounded,
        pct: _demandFor(const <String>['wifi', 'wants_wifi', 'has_wifi']),
      ),
      (
        label: 'AC',
        icon: Icons.ac_unit_rounded,
        pct: _demandFor(const <String>['ac', 'aircon', 'wants_ac', 'has_ac']),
      ),
      (
        label: 'Bathroom',
        icon: Icons.bathtub_outlined,
        pct: _demandFor(
          const <String>['bathroom', 'bath', 'wants_bathroom', 'has_bathroom'],
        ),
      ),
      (
        label: 'Kitchen',
        icon: Icons.kitchen_rounded,
        pct: _demandFor(
          const <String>['kitchen', 'wants_kitchen', 'has_kitchen'],
        ),
      ),
      (
        label: 'Parking',
        icon: Icons.local_parking_rounded,
        pct: _demandFor(
          const <String>['parking', 'wants_parking', 'has_parking'],
        ),
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(
                    Icons.insights_rounded,
                    size: 17,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      'Market Data for $city',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: <Widget>[
                  _MarketStatChip(
                    label: 'Data points',
                    value: '${analysis.totalSearches}',
                  ),
                  _MarketStatChip(
                    label: '${analysis.periodDays}-day Avg Budget',
                    value: analysis.avgBudget > 0
                        ? formatPeso(analysis.avgBudget)
                        : '—',
                  ),
                  if (analysis.avgRoomPrice > 0)
                    _MarketStatChip(
                      label: 'City Avg Rent',
                      value: formatPeso(analysis.avgRoomPrice),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(),
          const SizedBox(height: 12),
          Text(
            'SEEKER AMENITY DEMAND (LAST ${analysis.periodDays} DAYS)',
            style: AppTypography.eyebrow(
              color: AppColors.textMuted,
              size: 10,
            ),
          ),
          const SizedBox(height: 10),
          Column(
            children: demandBars.map((bar) {
              final progress = (bar.pct / 100.0).clamp(0.0, 1.0);
              final isHighDemand = bar.pct >= 60;
              return Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Row(
                  children: <Widget>[
                    Icon(
                      bar.icon,
                      size: 14.5,
                      color: isHighDemand
                          ? AppColors.primary
                          : AppColors.textMuted,
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 76,
                      child: Text(
                        bar.label,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 6,
                          backgroundColor: AppColors.border,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            isHighDemand
                                ? AppColors.primary
                                : AppColors.info,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 44,
                      child: Text(
                        '${bar.pct.toStringAsFixed(0)}%',
                        textAlign: TextAlign.right,
                        style: AppTypography.mono(
                          12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _MarketStatChip extends StatelessWidget {
  const _MarketStatChip({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9.5, vertical: 4.5),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Text.rich(
        TextSpan(
          children: <InlineSpan>[
            TextSpan(
              text: '$label: ',
              style: const TextStyle(
                fontSize: 11.2,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
            TextSpan(
              text: value,
              style: AppTypography.mono(
                11.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
