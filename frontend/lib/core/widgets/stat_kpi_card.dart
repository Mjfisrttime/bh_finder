import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Architectural editorial KPI card for Owner & Admin dashboards.
class StatKpiCard extends StatefulWidget {
  const StatKpiCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.accentColor = AppColors.primary,
    this.subBadgeText,
    this.subBadgeColor,
    this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accentColor;
  final String? subBadgeText;
  final Color? subBadgeColor;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  State<StatKpiCard> createState() => _StatKpiCardState();
}

class _StatKpiCardState extends State<StatKpiCard> {
  bool _hovered = false;

  Color _resolveBadgeColor() {
    if (widget.subBadgeColor != null) {
      return widget.subBadgeColor!;
    }
    final accent = widget.accentColor;
    if (accent == AppColors.warning) return AppColors.warningDark;
    if (accent == AppColors.secondary) return AppColors.secondaryDark;
    if (accent == AppColors.success) return AppColors.successDark;
    if (accent == AppColors.danger) return AppColors.dangerDark;
    return accent;
  }

  @override
  Widget build(BuildContext context) {
    final badgeColor = _resolveBadgeColor();

    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      tween: Tween<double>(begin: 0.0, end: 1.0),
      builder: (context, progress, child) {
        return Opacity(
          opacity: progress,
          child: Transform.translate(
            offset: Offset(0, (1 - progress) * 8),
            child: child,
          ),
        );
      },
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        cursor: widget.onTap != null
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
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
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: widget.onTap,
                splashColor: widget.accentColor.withValues(alpha: 0.06),
                hoverColor: Colors.transparent,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    // Subtle architectural top hairline accent
                    Container(
                      height: 2.5,
                      color: widget.accentColor.withValues(
                        alpha: _hovered ? 0.95 : 0.65,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: widget.accentColor.withValues(
                                    alpha: 0.09,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: widget.accentColor.withValues(
                                      alpha: 0.2,
                                    ),
                                  ),
                                ),
                                child: Icon(
                                  widget.icon,
                                  size: 20,
                                  color: widget.accentColor,
                                ),
                              ),
                              if (widget.subBadgeText != null &&
                                  widget.subBadgeText!.trim().isNotEmpty) ...<Widget>[
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Align(
                                    alignment: Alignment.centerRight,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8.5,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: badgeColor.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: badgeColor.withValues(
                                            alpha: 0.24,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        widget.subBadgeText!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: badgeColor,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.3,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            widget.value,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.mono(
                              28,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                              height: 1.12,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            widget.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: AppTypography.bodyFamily,
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                              letterSpacing: 0.4,
                            ),
                          ),
                          if (widget.subtitle != null &&
                              widget.subtitle!.trim().isNotEmpty) ...<Widget>[
                            const SizedBox(height: 5),
                            Text(
                              widget.subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: AppTypography.bodyFamily,
                                color: AppColors.textMuted,
                                fontSize: 11.8,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
