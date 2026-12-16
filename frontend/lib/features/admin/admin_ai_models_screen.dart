import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/models.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/widgets.dart';
import 'admin_repository.dart';

/// Flagship Admin AI Pricing Model Telemetry Console:
/// - Executive control bar to train all cities or individual cities with toggleable
///   room re-classification
/// - Per-city telemetry cards (mono sample breakdown, stacked architectural room tier
///   distribution bar, Legacy + LOW/MID/HIGH tiered models with version pills &
///   expandable JetBrains Mono learned SGD weights grid)
/// - Recent 20-row Training History DataTable (`model_training_log`)
class AdminAiModelsScreen extends ConsumerStatefulWidget {
  const AdminAiModelsScreen({super.key});

  @override
  ConsumerState<AdminAiModelsScreen> createState() =>
      _AdminAiModelsScreenState();
}

class _AdminAiModelsScreenState extends ConsumerState<AdminAiModelsScreen> {
  AiAdminStatusResponse? _status;
  bool _isLoading = true;
  bool _isTrainingAll = false;
  String? _trainingCity;
  bool _reclassifyRooms = true;
  Object? _error;
  TrainRunResult? _lastTrainResult;

  bool get _isTrainingAny => _isTrainingAll || _trainingCity != null;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final result = await ref.read(adminRepositoryProvider).getAiStatus();
      if (!mounted) return;
      setState(() {
        _status = result;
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

  Future<void> _runTraining({String? city}) async {
    if (_isTrainingAny) return;

    setState(() {
      if (city == null) {
        _isTrainingAll = true;
      } else {
        _trainingCity = city;
      }
    });

    try {
      final result = await ref.read(adminRepositoryProvider).trainModels(
            city: city,
            reclassifyRooms: _reclassifyRooms,
          );
      if (!mounted) return;

      AiAdminStatusResponse? refreshedStatus;
      try {
        refreshedStatus = await ref.read(adminRepositoryProvider).getAiStatus();
      } catch (_) {
        refreshedStatus = null;
      }
      if (!mounted) return;

      setState(() {
        _lastTrainResult = result;
        if (refreshedStatus != null) {
          _status = refreshedStatus;
        }
        _isTrainingAll = false;
        _trainingCity = null;
      });

      final anyTrained = result.success && result.modelsTrained > 0;
      final snackMessage = anyTrained
          ? result.message
          : (result.modelsSkipped > 0
              ? 'No models trained — ${result.modelsSkipped} model(s) skipped due to minimum sample thresholds (Tiered >= 10, Legacy >= 20).'
              : 'No models were trained — collect more samples to meet minimum thresholds (Tiered >= 10, Legacy >= 20).');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(snackMessage),
          backgroundColor: anyTrained
              ? AppColors.successDark
              : AppColors.warningDark,
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isTrainingAll = false;
        _trainingCity = null;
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
        _isTrainingAll = false;
        _trainingCity = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('AI training failed: $error'),
          backgroundColor: AppColors.dangerDark,
        ),
      );
    }
  }

  void _showTrainDetailsDialog(TrainRunResult result) {
    final formattedJson = const JsonEncoder.withIndent('  ').convert(
      result.details,
    );
    final anyTrained = result.success && result.modelsTrained > 0;

    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: anyTrained
                      ? AppColors.successLight
                      : AppColors.warningLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: (anyTrained ? AppColors.success : AppColors.warning)
                        .withValues(alpha: 0.28),
                  ),
                ),
                child: Icon(
                  anyTrained
                      ? Icons.auto_awesome_rounded
                      : Icons.warning_amber_rounded,
                  color: anyTrained
                      ? AppColors.successDark
                      : AppColors.warningDark,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Training Run Details',
                  style: AppTypography.display(19, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560, maxHeight: 460),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    result.message,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      _TelemetryTag(
                        label: '${result.modelsTrained} models trained',
                        color: anyTrained
                            ? AppColors.successDark
                            : AppColors.warningDark,
                        bg: anyTrained
                            ? AppColors.successLight
                            : AppColors.warningLight,
                        mono: true,
                      ),
                      if (result.modelsSkipped > 0)
                        _TelemetryTag(
                          label: '${result.modelsSkipped} models skipped',
                          color: AppColors.warningDark,
                          bg: AppColors.warningLight,
                          mono: true,
                        ),
                      _TelemetryTag(
                        label: '${result.citiesTrained.length} cities processed',
                        color: AppColors.primaryDark,
                        bg: AppColors.primaryLight,
                        mono: true,
                      ),
                      _TelemetryTag(
                        label: '${result.roomsReclassified} rooms reclassified',
                        color: AppColors.secondaryDark,
                        bg: AppColors.secondaryLight,
                        mono: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'RAW PAYLOAD REPORT',
                    style: AppTypography.eyebrow(
                      color: AppColors.textMuted,
                      size: 10.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.darkSurfaceDeep,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                    child: SelectableText(
                      formattedJson,
                      style: AppTypography.mono(
                        12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.scaffoldBackground,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: <Widget>[
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _status == null) {
      return const LoadingView(message: 'Loading AI pricing model console...');
    }

    if (_error != null && _status == null) {
      return ErrorStateView(
        title: 'Unable to load AI Model Console',
        error: _error,
        onRetry: _loadStatus,
      );
    }

    final status = _status!;
    final mobile = isMobile(context);

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _loadStatus,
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
                // Executive Control Bar
                _ExecutiveControlBar(
                  reclassifyRooms: _reclassifyRooms,
                  isTrainingAll: _isTrainingAll,
                  isTrainingAny: _isTrainingAny,
                  isRefreshing: _isLoading,
                  onToggleReclassify: (val) =>
                      setState(() => _reclassifyRooms = val),
                  onTrainAll: () => _runTraining(),
                  onRefresh: _loadStatus,
                ),

                // Detailed Training Results Banner
                if (_lastTrainResult != null) ...<Widget>[
                  const SizedBox(height: 16),
                  _TrainingResultBanner(
                    result: _lastTrainResult!,
                    onViewDetails: () =>
                        _showTrainDetailsDialog(_lastTrainResult!),
                    onDismiss: () => setState(() => _lastTrainResult = null),
                  ),
                ],

                const SizedBox(height: 20),

                // Global AI Summary KPIs
                LayoutBuilder(
                  builder: (context, constraints) {
                    const spacing = 14.0;
                    final width = constraints.maxWidth;
                    final cols = width >= 920 ? 4 : (width >= 560 ? 2 : 1);
                    final itemWidth = (width - spacing * (cols - 1)) / cols;

                    final cards = <Widget>[
                      StatKpiCard(
                        icon: Icons.location_city_rounded,
                        label: 'Monitored Cities',
                        value: '${status.cities.length}',
                        accentColor: AppColors.primary,
                      ),
                      StatKpiCard(
                        icon: Icons.verified_rounded,
                        label: 'Trained Cities',
                        value: '${status.trainedCitiesCount}',
                        accentColor: AppColors.success,
                        subBadgeText: status.cities.isNotEmpty
                            ? '${((status.trainedCitiesCount / status.cities.length) * 100).round()}% ready'
                            : null,
                        subBadgeColor: AppColors.successDark,
                      ),
                      StatKpiCard(
                        icon: Icons.dataset_rounded,
                        label: 'Total Training Samples',
                        value: '${status.totalTrainingSamples}',
                        accentColor: AppColors.secondary,
                      ),
                      StatKpiCard(
                        icon: Icons.history_rounded,
                        label: 'Recent Training Logs',
                        value: '${status.trainingLogs.length}',
                        accentColor: AppColors.info,
                      ),
                    ];

                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: cards
                          .map((c) => SizedBox(width: itemWidth, child: c))
                          .toList(),
                    );
                  },
                ),

                const SizedBox(height: 30),

                // Section: Per-City AI Telemetry Cards
                Text(
                  'CITY MODEL TELEMETRY',
                  style: AppTypography.eyebrow(color: AppColors.textMuted),
                ),
                const SizedBox(height: 4),
                Text(
                  'Per-City AI Models & Weights',
                  style: AppTypography.display(21, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  'Inspect training samples, room tier distribution, MSE convergence, and learned SGD regression weights for each city.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textMuted,
                      ),
                ),
                const SizedBox(height: 16),

                if (status.cities.isEmpty)
                  const _ConsoleSurfaceBox(
                    child: EmptyStateView(
                      icon: Icons.psychology_outlined,
                      title: 'No cities with room or training data yet',
                      description:
                          'Add boarding houses and rooms or collect seeker clicks to begin training city models.',
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: status.cities.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 18),
                    itemBuilder: (context, index) {
                      final citySummary = status.cities[index];
                      return _CityTelemetryCard(
                        summary: citySummary,
                        isTrainingThisCity: _trainingCity == citySummary.city,
                        isTrainingAny: _isTrainingAny,
                        onTrainCity: () =>
                            _runTraining(city: citySummary.city),
                      );
                    },
                  ),

                const SizedBox(height: 32),

                // Section: Recent Training History
                Text(
                  'TRAINING AUDIT TRAIL',
                  style: AppTypography.eyebrow(color: AppColors.textMuted),
                ),
                const SizedBox(height: 4),
                Text(
                  'Recent Training History',
                  style: AppTypography.display(21, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  'Latest 20 model training runs recorded in model_training_log.',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: AppColors.textMuted),
                ),
                const SizedBox(height: 16),

                if (status.trainingLogs.isEmpty)
                  const _ConsoleSurfaceBox(
                    child: EmptyStateView(
                      compact: true,
                      icon: Icons.history_toggle_off_rounded,
                      title: 'No training runs logged yet',
                      description:
                          'Click "Train All Cities" or train a specific city above to record your first run.',
                    ),
                  )
                else
                  _TrainingHistorySection(logs: status.trainingLogs),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ConsoleSurfaceBox extends StatelessWidget {
  const _ConsoleSurfaceBox({required this.child});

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

class _ExecutiveControlBar extends StatelessWidget {
  const _ExecutiveControlBar({
    required this.reclassifyRooms,
    required this.isTrainingAll,
    required this.isTrainingAny,
    required this.isRefreshing,
    required this.onToggleReclassify,
    required this.onTrainAll,
    required this.onRefresh,
  });

  final bool reclassifyRooms;
  final bool isTrainingAll;
  final bool isTrainingAny;
  final bool isRefreshing;
  final ValueChanged<bool> onToggleReclassify;
  final VoidCallback onTrainAll;
  final VoidCallback onRefresh;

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
          Container(height: 3, color: AppColors.primary),
          Padding(
            padding: EdgeInsets.all(mobile ? 18 : 24),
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
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: AppColors.darkSurface,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(color: AppColors.primary),
                          ),
                          child: const Icon(
                            Icons.psychology_rounded,
                            color: AppColors.scaffoldBackground,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'ML TELEMETRY CONSOLE',
                                style: AppTypography.eyebrow(),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'AI Pricing Model Console',
                                style: AppTypography.display(
                                  mobile ? 21 : 25,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 3),
                              const Text(
                                'L2-regularized SGD regression models for city-level & tiered (LOW / MID / HIGH) room pricing.',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        OutlinedButton.icon(
                          onPressed: (isTrainingAny || isRefreshing)
                              ? null
                              : onRefresh,
                          icon: const Icon(Icons.refresh_rounded, size: 17),
                          label: const Text('Refresh'),
                        ),
                        GradientButton(
                          label: isTrainingAll
                              ? 'Training All Cities...'
                              : 'Train All Cities',
                          icon: Icons.play_arrow_rounded,
                          isLoading: isTrainingAll,
                          onPressed: isTrainingAny ? null : onTrainAll,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Divider(height: 1),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 16,
                  runSpacing: 10,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Switch(
                          value: reclassifyRooms,
                          onChanged: isTrainingAny ? null : onToggleReclassify,
                        ),
                        const SizedBox(width: 10),
                        const Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Reclassify Rooms',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                'Recomputes quality_score and BASIC / STANDARD / PREMIUM tiers before training.',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 12.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const _TelemetryTag(
                      label: 'THRESHOLDS · TIERED >= 10 · LEGACY >= 20',
                      color: AppColors.textSecondary,
                      bg: AppColors.surfaceMuted,
                      mono: true,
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

class _TrainingResultBanner extends StatelessWidget {
  const _TrainingResultBanner({
    required this.result,
    required this.onViewDetails,
    required this.onDismiss,
  });

  final TrainRunResult result;
  final VoidCallback onViewDetails;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final isTrainedSuccess = result.success && result.modelsTrained > 0;
    final accent =
        isTrainedSuccess ? AppColors.successDark : AppColors.warningDark;
    final borderAccent =
        isTrainedSuccess ? AppColors.success : AppColors.warning;
    final bg =
        isTrainedSuccess ? AppColors.successLight : AppColors.warningLight;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderAccent.withValues(alpha: 0.36)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                isTrainedSuccess
                    ? Icons.check_circle_rounded
                    : Icons.warning_amber_rounded,
                color: accent,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isTrainedSuccess
                      ? result.message
                      : 'No models trained — skipped due to sample thresholds',
                  style: TextStyle(
                    color: accent,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: onViewDetails,
                style: TextButton.styleFrom(foregroundColor: accent),
                icon: const Icon(Icons.code_rounded, size: 16),
                label: const Text('Details'),
              ),
              IconButton(
                tooltip: 'Dismiss',
                onPressed: onDismiss,
                icon: Icon(Icons.close_rounded, size: 18, color: accent),
              ),
            ],
          ),
          if (!isTrainedSuccess) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              result.modelsSkipped > 0
                  ? '${result.modelsSkipped} model(s) were skipped because available training samples are below minimum thresholds (Tiered >= 10, Legacy >= 20). Pricing falls back to market averages until enough samples are collected.'
                  : 'No models met minimum training sample thresholds (Tiered >= 10, Legacy >= 20). Pricing falls back to market averages until enough samples are collected.',
              style: const TextStyle(
                color: AppColors.warningDark,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                height: 1.45,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              _TelemetryTag(
                label: 'Models Trained: ${result.modelsTrained}',
                color: accent,
                bg: AppColors.surface.withValues(alpha: 0.85),
                mono: true,
              ),
              if (result.modelsSkipped > 0)
                _TelemetryTag(
                  label: 'Skipped: ${result.modelsSkipped}',
                  color: AppColors.warningDark,
                  bg: AppColors.surface.withValues(alpha: 0.85),
                  mono: true,
                ),
              _TelemetryTag(
                label: 'Reclassified: ${result.roomsReclassified} rooms',
                color: accent,
                bg: AppColors.surface.withValues(alpha: 0.85),
                mono: true,
              ),
              ...result.citiesTrained.map(
                (city) => _TelemetryTag(
                  label: isTrainedSuccess ? 'Trained: $city' : 'Checked: $city',
                  color: isTrainedSuccess
                      ? AppColors.primaryDark
                      : AppColors.warningDark,
                  bg: AppColors.surface.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CityTelemetryCard extends StatelessWidget {
  const _CityTelemetryCard({
    required this.summary,
    required this.isTrainingThisCity,
    required this.isTrainingAny,
    required this.onTrainCity,
  });

  final CityAiAdminSummary summary;
  final bool isTrainingThisCity;
  final bool isTrainingAny;
  final VoidCallback onTrainCity;

  int _roomCountForTier(String code, String label) {
    return summary.tierCounts[code] ??
        summary.tierCounts[label] ??
        summary.tierCounts[code.toUpperCase()] ??
        summary.tierCounts[label.toUpperCase()] ??
        0;
  }

  int _sampleCountForTier(String code, String label) {
    return summary.tierSampleCounts[code] ??
        summary.tierSampleCounts[label] ??
        summary.tierSampleCounts[code.toUpperCase()] ??
        summary.tierSampleCounts[label.toUpperCase()] ??
        0;
  }

  @override
  Widget build(BuildContext context) {
    final lowRooms = _roomCountForTier('LOW', 'BASIC');
    final midRooms = _roomCountForTier('MID', 'STANDARD');
    final highRooms = _roomCountForTier('HIGH', 'PREMIUM');
    final classifiedTotal = lowRooms + midRooms + highRooms;

    final lowSamples = _sampleCountForTier('LOW', 'BASIC');
    final midSamples = _sampleCountForTier('MID', 'STANDARD');
    final highSamples = _sampleCountForTier('HIGH', 'PREMIUM');

    final models = <_ModelRowItem>[
      _ModelRowItem(
        title: 'Legacy City Model',
        tierCode: null,
        minSamples: 20,
        weights: summary.legacyModel,
        availableSamples: summary.trainingSamples,
      ),
      _ModelRowItem(
        title: 'LOW Tier (BASIC)',
        tierCode: 'LOW',
        minSamples: 10,
        weights: summary.tieredModels['LOW'] ?? summary.tieredModels['BASIC'],
        availableSamples: lowSamples,
      ),
      _ModelRowItem(
        title: 'MID Tier (STANDARD)',
        tierCode: 'MID',
        minSamples: 10,
        weights:
            summary.tieredModels['MID'] ?? summary.tieredModels['STANDARD'],
        availableSamples: midSamples,
      ),
      _ModelRowItem(
        title: 'HIGH Tier (PREMIUM)',
        tierCode: 'HIGH',
        minSamples: 10,
        weights: summary.tieredModels['HIGH'] ?? summary.tieredModels['PREMIUM'],
        availableSamples: highSamples,
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // City Header + Train City CTA
          Wrap(
            spacing: 14,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: summary.isTrained
                          ? AppColors.successLight
                          : AppColors.warningLight,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: (summary.isTrained
                                ? AppColors.success
                                : AppColors.warning)
                            .withValues(alpha: 0.28),
                      ),
                    ),
                    child: Icon(
                      Icons.location_city_rounded,
                      color: summary.isTrained
                          ? AppColors.successDark
                          : AppColors.warningDark,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Wrap(
                          spacing: 10,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            Text(
                              summary.city,
                              style: AppTypography.display(
                                21,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            _ModelStatusPill(isTrained: summary.isTrained),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          summary.lastTrained != null
                              ? 'Last trained: ${formatDate(summary.lastTrained, includeTime: true)}'
                              : 'Not yet trained — collect clicks or run training',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              FilledButton.icon(
                onPressed: isTrainingAny ? null : onTrainCity,
                icon: isTrainingThisCity
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.model_training_rounded, size: 17),
                label: Text(
                  isTrainingThisCity
                      ? 'Training ${summary.city}...'
                      : 'Train ${summary.city}',
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Sample Breakdown Chips + Stacked Room Tier Distribution Bar
          LayoutBuilder(
            builder: (context, constraints) {
              final sideBySide = constraints.maxWidth >= 740;

              final sampleBox = Container(
                padding: const EdgeInsets.all(15),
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
                          Icons.dataset_outlined,
                          size: 15,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'TRAINING SAMPLE BREAKDOWN',
                            style: AppTypography.eyebrow(
                              color: AppColors.textSecondary,
                              size: 10.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 11),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        _SampleChip(
                          segment: 'TOTAL',
                          count: summary.trainingSamples,
                          color: AppColors.textPrimary,
                          bg: AppColors.surfaceMuted,
                          borderColor: AppColors.borderStrong,
                        ),
                        _SampleChip(
                          segment: 'LOW',
                          count: lowSamples,
                          color: AppColors.warningDark,
                          bg: AppColors.warningLight,
                          borderColor:
                              AppColors.warning.withValues(alpha: 0.3),
                        ),
                        _SampleChip(
                          segment: 'MID',
                          count: midSamples,
                          color: AppColors.primaryDark,
                          bg: AppColors.primaryLight,
                          borderColor:
                              AppColors.primary.withValues(alpha: 0.25),
                        ),
                        _SampleChip(
                          segment: 'HIGH',
                          count: highSamples,
                          color: AppColors.secondaryDark,
                          bg: AppColors.secondaryLight,
                          borderColor:
                              AppColors.secondary.withValues(alpha: 0.3),
                        ),
                      ],
                    ),
                  ],
                ),
              );

              final tierBarBox = Container(
                padding: const EdgeInsets.all(15),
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
                          Icons.bar_chart_rounded,
                          size: 15,
                          color: AppColors.secondary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'ROOM TIER DISTRIBUTION',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.eyebrow(
                              color: AppColors.textSecondary,
                              size: 10.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${classifiedTotal > 0 ? classifiedTotal : summary.totalRooms} rooms',
                          style: AppTypography.mono(
                            12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 11),
                    _TierDistributionBar(
                      basicCount: lowRooms,
                      standardCount: midRooms,
                      premiumCount: highRooms,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      children: <Widget>[
                        _LegendDot(
                          color: AppColors.warning,
                          label: 'BASIC',
                          count: lowRooms,
                        ),
                        _LegendDot(
                          color: AppColors.primary,
                          label: 'STANDARD',
                          count: midRooms,
                        ),
                        _LegendDot(
                          color: AppColors.secondary,
                          label: 'PREMIUM',
                          count: highRooms,
                        ),
                      ],
                    ),
                  ],
                ),
              );

              if (sideBySide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(child: sampleBox),
                    const SizedBox(width: 14),
                    Expanded(child: tierBarBox),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  sampleBox,
                  const SizedBox(height: 12),
                  tierBarBox,
                ],
              );
            },
          ),

          const SizedBox(height: 18),

          // Models List (Legacy + LOW / MID / HIGH) with Expandable Learned Weights Grid
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: <Widget>[
                for (int i = 0; i < models.length; i++) ...<Widget>[
                  if (i > 0) const Divider(height: 1),
                  _ModelWeightsExpansionRow(item: models[i]),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SampleChip extends StatelessWidget {
  const _SampleChip({
    required this.segment,
    required this.count,
    required this.color,
    required this.bg,
    required this.borderColor,
  });

  final String segment;
  final int count;
  final Color color;
  final Color bg;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            segment,
            style: TextStyle(
              color: color.withValues(alpha: 0.85),
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$count',
            style: AppTypography.mono(
              12.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _ModelRowItem {
  const _ModelRowItem({
    required this.title,
    required this.tierCode,
    required this.minSamples,
    required this.weights,
    required this.availableSamples,
  });

  final String title;
  final String? tierCode;
  final int minSamples;
  final TierModelWeights? weights;
  final int availableSamples;
}

class _ModelWeightsExpansionRow extends StatelessWidget {
  const _ModelWeightsExpansionRow({required this.item});

  final _ModelRowItem item;

  @override
  Widget build(BuildContext context) {
    final w = item.weights;
    final isTrained = w != null && w.isTrained;
    final samplesUsed = isTrained ? w.trainingSamples : item.availableSamples;
    final hasVersion =
        isTrained && w.modelVersion != null && w.modelVersion!.trim().isNotEmpty;

    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        backgroundColor: AppColors.surfaceElevated,
        collapsedBackgroundColor: AppColors.surface,
        iconColor: AppColors.primary,
        collapsedIconColor: AppColors.textMuted,
        title: Wrap(
          spacing: 14,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            SizedBox(
              width: 185,
              child: item.tierCode == null
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8.5,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.darkSurface,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'LEGACY',
                            style: TextStyle(
                              color: AppColors.scaffoldBackground,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Flexible(
                          child: Text(
                            'City Model',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.3,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        TierBadge(tier: item.tierCode, compact: true),
                        const SizedBox(width: 8),
                        Text(
                          item.tierCode!,
                          style: AppTypography.mono(
                            11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
            ),
            _ModelStatusPill(isTrained: isTrained),
            _InlineMetric(
              label: 'Samples',
              value: isTrained
                  ? '$samplesUsed'
                  : '$samplesUsed / ${item.minSamples} min',
              mono: true,
            ),
            _InlineMetric(
              label: 'MSE',
              value: isTrained ? w.finalError.toStringAsFixed(6) : '—',
              mono: true,
            ),
            if (hasVersion)
              _TelemetryTag(
                label: w.modelVersion!,
                color: AppColors.info,
                bg: AppColors.infoLight,
                mono: true,
              ),
            _InlineMetric(
              label: 'Trained',
              value: isTrained
                  ? formatDate(w.lastTrained, includeTime: true)
                  : 'Never',
            ),
          ],
        ),
        children: <Widget>[
          if (!isTrained)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.warningLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.warning.withValues(alpha: 0.32),
                ),
              ),
              child: Text(
                'This model needs at least ${item.minSamples} training samples in this segment '
                '(currently ${item.availableSamples}). Pricing falls back automatically until trained.',
                style: const TextStyle(
                  color: AppColors.warningDark,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const Divider(height: 1),
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    Text(
                      'LEARNED SGD WEIGHTS',
                      style: AppTypography.eyebrow(
                        color: AppColors.textSecondary,
                        size: 10.5,
                      ),
                    ),
                    if (hasVersion) ...<Widget>[
                      const SizedBox(width: 10),
                      _TelemetryTag(
                        label: 'v · ${w.modelVersion}',
                        color: AppColors.textSecondary,
                        bg: AppColors.surfaceMuted,
                        mono: true,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                LayoutBuilder(
                  builder: (context, constraints) {
                    const spacing = 10.0;
                    final width = constraints.maxWidth;
                    final cols = width >= 920
                        ? 7
                        : (width >= 600 ? 4 : (width >= 380 ? 2 : 1));
                    final tileWidth = (width - spacing * (cols - 1)) / cols;

                    final weightEntries = <({String name, double value})>[
                      (name: 'w_budget', value: w.wBudget),
                      (name: 'w_wifi', value: w.wWifi),
                      (name: 'w_ac', value: w.wAc),
                      (name: 'w_bathroom', value: w.wBathroom),
                      (name: 'w_kitchen', value: w.wKitchen),
                      (name: 'w_parking', value: w.wParking),
                      (name: 'bias', value: w.bias),
                    ];

                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: weightEntries
                          .map(
                            (entry) => SizedBox(
                              width: tileWidth,
                              child: _WeightTile(
                                name: entry.name,
                                value: entry.value,
                              ),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _WeightTile extends StatelessWidget {
  const _WeightTile({
    required this.name,
    required this.value,
  });

  final String name;
  final double value;

  @override
  Widget build(BuildContext context) {
    final isPositive = value >= 0;
    final accent = isPositive ? AppColors.successDark : AppColors.dangerDark;
    final rail = isPositive ? AppColors.success : AppColors.danger;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            height: 2,
            color: rail.withValues(alpha: 0.75),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.mono(
                    11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${isPositive ? '+' : ''}${value.toStringAsFixed(6)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.mono(
                    12.5,
                    fontWeight: FontWeight.w700,
                    color: accent,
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

class _TierDistributionBar extends StatelessWidget {
  const _TierDistributionBar({
    required this.basicCount,
    required this.standardCount,
    required this.premiumCount,
  });

  final int basicCount;
  final int standardCount;
  final int premiumCount;

  @override
  Widget build(BuildContext context) {
    final total = basicCount + standardCount + premiumCount;
    if (total <= 0) {
      return Container(
        height: 10,
        decoration: BoxDecoration(
          color: AppColors.border,
          borderRadius: BorderRadius.circular(4),
        ),
      );
    }

    final segments = <Widget>[];
    void addSegment(int count, Color color) {
      if (count <= 0) return;
      if (segments.isNotEmpty) {
        segments.add(const SizedBox(width: 2));
      }
      segments.add(
        Expanded(
          flex: count,
          child: Container(color: color),
        ),
      );
    }

    addSegment(basicCount, AppColors.warning);
    addSegment(standardCount, AppColors.primary);
    addSegment(premiumCount, AppColors.secondary);

    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 10,
        child: Row(children: segments),
      ),
    );
  }
}

class _TrainingHistorySection extends StatelessWidget {
  const _TrainingHistorySection({required this.logs});

  final List<TrainingLogEntry> logs;

  static const TextStyle _colHeaderStyle = TextStyle(
    fontFamily: AppTypography.bodyFamily,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.9,
    color: AppColors.textSecondary,
  );

  @override
  Widget build(BuildContext context) {
    final visibleLogs = logs.take(20).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 820) {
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
                constraints: const BoxConstraints(minWidth: 920),
                child: DataTable(
                  headingRowColor: const WidgetStatePropertyAll<Color>(
                    AppColors.surfaceMuted,
                  ),
                  headingRowHeight: 46,
                  columnSpacing: 22,
                  horizontalMargin: 20,
                  dividerThickness: 1,
                  columns: const <DataColumn>[
                    DataColumn(label: Text('CITY', style: _colHeaderStyle)),
                    DataColumn(
                      label: Text('MODEL TYPE', style: _colHeaderStyle),
                    ),
                    DataColumn(label: Text('TIER', style: _colHeaderStyle)),
                    DataColumn(
                      numeric: true,
                      label: Text('SAMPLES', style: _colHeaderStyle),
                    ),
                    DataColumn(
                      numeric: true,
                      label: Text('FINAL MSE', style: _colHeaderStyle),
                    ),
                    DataColumn(
                      numeric: true,
                      label: Text('ITERATIONS', style: _colHeaderStyle),
                    ),
                    DataColumn(
                      label: Text('TRAINED AT', style: _colHeaderStyle),
                    ),
                  ],
                  rows: visibleLogs.map((log) {
                    return DataRow(
                      cells: <DataCell>[
                        DataCell(
                          Text(
                            log.city,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        DataCell(_ModelTypeBadge(modelType: log.modelType)),
                        DataCell(
                          log.tier == null || log.tier!.isEmpty
                              ? const _TelemetryTag(
                                  label: 'ALL',
                                  color: AppColors.textSecondary,
                                  bg: AppColors.surfaceMuted,
                                  mono: true,
                                )
                              : TierBadge(tier: log.tier, compact: true),
                        ),
                        DataCell(
                          Text(
                            '${log.samplesUsed}',
                            style: AppTypography.mono(
                              12.8,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            log.finalError != null
                                ? log.finalError!.toStringAsFixed(6)
                                : '—',
                            style: AppTypography.mono(
                              12.8,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            log.iterations != null ? '${log.iterations}' : '—',
                            style: AppTypography.mono(
                              12.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            formatDate(log.trainedAt, includeTime: true),
                            style: AppTypography.mono(
                              12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMuted,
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

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: visibleLogs.length,
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final log = visibleLogs[index];
            return Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
                boxShadow: AppShadows.card,
              ),
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Row(
                          children: <Widget>[
                            Flexible(
                              child: Text(
                                log.city,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.display(
                                  16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _ModelTypeBadge(modelType: log.modelType),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (log.tier == null || log.tier!.isEmpty)
                        const _TelemetryTag(
                          label: 'ALL',
                          color: AppColors.textSecondary,
                          bg: AppColors.surfaceMuted,
                          mono: true,
                        )
                      else
                        TierBadge(tier: log.tier, compact: true),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 14,
                    runSpacing: 6,
                    children: <Widget>[
                      _InlineMetric(
                        label: 'Samples',
                        value: '${log.samplesUsed}',
                        mono: true,
                      ),
                      _InlineMetric(
                        label: 'MSE',
                        value: log.finalError != null
                            ? log.finalError!.toStringAsFixed(6)
                            : '—',
                        mono: true,
                      ),
                      _InlineMetric(
                        label: 'Iterations',
                        value: log.iterations != null
                            ? '${log.iterations}'
                            : '—',
                        mono: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    formatDate(log.trainedAt, includeTime: true),
                    style: AppTypography.mono(
                      11.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _ModelStatusPill extends StatelessWidget {
  const _ModelStatusPill({required this.isTrained});

  final bool isTrained;

  @override
  Widget build(BuildContext context) {
    final accent = isTrained ? AppColors.success : AppColors.warning;
    final fg = isTrained ? AppColors.successDark : AppColors.warningDark;
    final bg = isTrained ? AppColors.successLight : AppColors.warningLight;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.5, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            isTrained
                ? Icons.check_circle_rounded
                : Icons.hourglass_bottom_rounded,
            size: 13,
            color: fg,
          ),
          const SizedBox(width: 4.5),
          Text(
            isTrained ? 'Trained' : 'Needs data',
            style: TextStyle(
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

class _ModelTypeBadge extends StatelessWidget {
  const _ModelTypeBadge({required this.modelType});

  final String modelType;

  @override
  Widget build(BuildContext context) {
    final normalized = modelType.trim().toUpperCase();
    final Color bg;
    final Color fg;

    switch (normalized) {
      case 'LEGACY':
        bg = AppColors.surfaceMuted;
        fg = AppColors.textPrimary;
        break;
      case 'HYBRID':
        bg = AppColors.secondaryLight;
        fg = AppColors.secondaryDark;
        break;
      case 'TIERED':
      default:
        bg = AppColors.primaryLight;
        fg = AppColors.primaryDark;
        break;
    }

    return _TelemetryTag(label: normalized, color: fg, bg: bg, mono: true);
  }
}

class _TelemetryTag extends StatelessWidget {
  const _TelemetryTag({
    required this.label,
    required this.color,
    required this.bg,
    this.mono = false,
  });

  final String label;
  final Color color;
  final Color bg;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Text(
        label,
        style: mono
            ? AppTypography.mono(
                11.2,
                fontWeight: FontWeight.w700,
                color: color,
              )
            : TextStyle(
                color: color,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
      ),
    );
  }
}

class _InlineMetric extends StatelessWidget {
  const _InlineMetric({
    required this.label,
    required this.value,
    this.mono = false,
  });

  final String label;
  final String value;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: <InlineSpan>[
          TextSpan(
            text: '$label: ',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
          TextSpan(
            text: value,
            style: mono
                ? AppTypography.mono(
                    12.3,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  )
                : const TextStyle(
                    fontSize: 12.3,
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
    required this.count,
  });

  final Color color;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '$label: ',
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
            color: AppColors.textMuted,
          ),
        ),
        Text(
          '$count',
          style: AppTypography.mono(
            11.8,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
