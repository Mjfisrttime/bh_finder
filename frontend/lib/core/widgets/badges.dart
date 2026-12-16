import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/json_parsers.dart';

/// Displays the AI room tier (`BASIC` / `STANDARD` / `PREMIUM`).
class TierBadge extends StatelessWidget {
  const TierBadge({
    super.key,
    required this.tier,
    this.tierLabel,
    this.compact = false,
  });

  final String? tier;
  final String? tierLabel;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final label = (tierLabel != null && tierLabel!.trim().isNotEmpty)
        ? tierLabel!.trim().toUpperCase()
        : tierCodeToLabel(tier);

    late final Color bg;
    late final Color fg;
    late final Color border;
    late final IconData icon;

    switch (label) {
      case 'PREMIUM':
      case 'HIGH':
        bg = AppColors.secondaryLight;
        fg = AppColors.secondaryDark;
        border = AppColors.secondary.withValues(alpha: 0.28);
        icon = Icons.workspace_premium_rounded;
        break;
      case 'BASIC':
      case 'LOW':
        bg = AppColors.warningLight;
        fg = AppColors.warningDark;
        border = AppColors.warning.withValues(alpha: 0.30);
        icon = Icons.savings_outlined;
        break;
      case 'STANDARD':
      case 'MID':
      default:
        bg = AppColors.primaryLight;
        fg = AppColors.primary;
        border = AppColors.primary.withValues(alpha: 0.24);
        icon = Icons.verified_outlined;
        break;
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7.5 : 9.5,
        vertical: compact ? 3 : 4.5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: compact ? 12 : 13.5, color: fg),
          const SizedBox(width: 4.5),
          Text(
            label,
            style: TextStyle(
              fontFamily: AppTypography.bodyFamily,
              color: fg,
              fontSize: compact ? 10.5 : 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.65,
            ),
          ),
        ],
      ),
    );
  }
}

/// Displays an AI search match percentage badge (`100%`, `high`, `medium`, `low`).
class MatchScoreBadge extends StatelessWidget {
  const MatchScoreBadge({
    super.key,
    required this.matchScore,
    this.badgeLevel,
    this.showLabel = true,
  });

  final double matchScore;
  final String? badgeLevel;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final rounded = matchScore.round().clamp(0, 100);
    final level = (badgeLevel ?? '').trim().toLowerCase();
    final isPerfect = rounded >= 98 || level == 'perfect' || level == '100%';
    final isHigh = !isPerfect && (rounded >= 75 || level == 'high');
    final isMedium =
        !isPerfect && !isHigh && (rounded >= 50 || level == 'medium');

    final text = showLabel ? '$rounded% Match' : '$rounded%';

    if (isPerfect) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 9.5, vertical: 5),
        decoration: BoxDecoration(
          gradient: AppGradients.emeraldGradient,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.successDark),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.auto_awesome_rounded,
              size: 13,
              color: Colors.white,
            ),
            const SizedBox(width: 4.5),
            Text(
              text,
              style: AppTypography.mono(
                11.5,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: 0.0,
              ),
            ),
          ],
        ),
      );
    }

    late final Color bg;
    late final Color fg;
    late final Color border;

    if (isHigh) {
      bg = AppColors.successLight;
      fg = AppColors.successDark;
      border = AppColors.success.withValues(alpha: 0.30);
    } else if (isMedium) {
      bg = AppColors.warningLight;
      fg = AppColors.warningDark;
      border = AppColors.warning.withValues(alpha: 0.30);
    } else {
      bg = AppColors.dangerLight;
      fg = AppColors.dangerDark;
      border = AppColors.danger.withValues(alpha: 0.28);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9.5, vertical: 4.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.bolt_rounded, size: 13, color: fg),
          const SizedBox(width: 3.5),
          Text(
            text,
            style: AppTypography.mono(
              11.5,
              fontWeight: FontWeight.w700,
              color: fg,
              letterSpacing: 0.0,
            ),
          ),
        ],
      ),
    );
  }
}

/// Displays room occupancy status (`Available` / `Occupied`).
class RoomStatusBadge extends StatelessWidget {
  const RoomStatusBadge({
    super.key,
    required this.status,
    this.compact = false,
  });

  final String status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isAvailable = status.trim().toLowerCase() == 'available';
    final bg = isAvailable ? AppColors.successLight : AppColors.dangerLight;
    final fg = isAvailable ? AppColors.successDark : AppColors.dangerDark;
    final dot = isAvailable ? AppColors.success : AppColors.danger;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 9.5,
        vertical: compact ? 3 : 4.5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: dot.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 6.5,
            height: 6.5,
            decoration: BoxDecoration(
              color: dot,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            isAvailable ? 'Available' : 'Occupied',
            style: TextStyle(
              fontFamily: AppTypography.bodyFamily,
              color: fg,
              fontSize: compact ? 11 : 11.8,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Displays AI pricing comparison status (`optimal`, `high`, `low`).
class PriceStatusBadge extends StatelessWidget {
  const PriceStatusBadge({
    super.key,
    required this.priceStatus,
    this.diffPercent,
  });

  final String priceStatus;
  final double? diffPercent;

  @override
  Widget build(BuildContext context) {
    final normalized = priceStatus.trim().toLowerCase();
    late final Color bg;
    late final Color fg;
    late final IconData icon;
    late final String label;

    switch (normalized) {
      case 'high':
        bg = AppColors.dangerLight;
        fg = AppColors.dangerDark;
        icon = Icons.trending_up_rounded;
        label = diffPercent != null
            ? 'Above Market (+${diffPercent!.abs().toStringAsFixed(0)}%)'
            : 'Above Market';
        break;
      case 'low':
        bg = AppColors.warningLight;
        fg = AppColors.warningDark;
        icon = Icons.trending_down_rounded;
        label = diffPercent != null
            ? 'Below Market (-${diffPercent!.abs().toStringAsFixed(0)}%)'
            : 'Below Market';
        break;
      case 'optimal':
      default:
        bg = AppColors.successLight;
        fg = AppColors.successDark;
        icon = Icons.check_circle_outline_rounded;
        label = 'Optimal Price';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9.5, vertical: 4.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: fg.withValues(alpha: 0.26)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 13.5, color: fg),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontFamily: AppTypography.bodyFamily,
              color: fg,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Renders warm sand amenity pills for WiFi, AC, Private Bath, Kitchen, and Parking.
class AmenityChipList extends StatelessWidget {
  const AmenityChipList({
    super.key,
    required this.hasWifi,
    required this.hasAc,
    required this.hasBathroom,
    required this.hasKitchen,
    required this.hasParking,
    this.compact = false,
    this.showEmptyPlaceholder = true,
  });

  final bool hasWifi;
  final bool hasAc;
  final bool hasBathroom;
  final bool hasKitchen;
  final bool hasParking;
  final bool compact;
  final bool showEmptyPlaceholder;

  @override
  Widget build(BuildContext context) {
    final items = <_AmenityItem>[
      if (hasWifi) const _AmenityItem('WiFi', Icons.wifi_rounded),
      if (hasAc) const _AmenityItem('AC', Icons.ac_unit_rounded),
      if (hasBathroom) const _AmenityItem('Bath', Icons.bathtub_outlined),
      if (hasKitchen) const _AmenityItem('Kitchen', Icons.kitchen_rounded),
      if (hasParking) const _AmenityItem('Parking', Icons.local_parking_rounded),
    ];

    if (items.isEmpty) {
      if (!showEmptyPlaceholder) return const SizedBox.shrink();
      return Text(
        'Basic room (no listed amenities)',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textMuted,
            ),
      );
    }

    return Wrap(
      spacing: compact ? 6 : 7,
      runSpacing: compact ? 6 : 7,
      children: items.map((item) {
        return Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 9.5,
            vertical: compact ? 3.5 : 4.5,
          ),
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                item.icon,
                size: compact ? 12.5 : 14,
                color: AppColors.primary,
              ),
              const SizedBox(width: 5),
              Text(
                item.label,
                style: TextStyle(
                  fontFamily: AppTypography.bodyFamily,
                  fontSize: compact ? 11.5 : 12.2,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _AmenityItem {
  const _AmenityItem(this.label, this.icon);

  final String label;
  final IconData icon;
}
