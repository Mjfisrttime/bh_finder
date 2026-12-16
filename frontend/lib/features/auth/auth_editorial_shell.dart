import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Shared two-column Architectural Editorial split layout for Login & Register
/// screens: deep obsidian-pine brand panel with blueprint grid geometry on the
/// left (desktop `>= 900px`) or compact top editorial header on mobile/tablet,
/// paired with a warm-ivory precision form canvas.
class AuthEditorialShell extends StatelessWidget {
  const AuthEditorialShell({
    super.key,
    required this.eyebrow,
    required this.brandStatement,
    required this.brandSubtitle,
    required this.onBackToHome,
    required this.formContent,
    this.formMaxWidth = 440,
  });

  final String eyebrow;
  final String brandStatement;
  final String brandSubtitle;
  final VoidCallback onBackToHome;
  final Widget formContent;
  final double formMaxWidth;

  static const List<_AuthValuePillar> _pillars = <_AuthValuePillar>[
    _AuthValuePillar(
      icon: Icons.auto_graph_rounded,
      title: 'Tiered AI Pricing',
      description:
          'Benchmark rooms with Basic, Standard, and Premium local market intelligence.',
    ),
    _AuthValuePillar(
      icon: Icons.map_outlined,
      title: 'Live Map Discovery',
      description:
          'Pin verified locations so nearby seekers find vacant rooms effortlessly.',
    ),
    _AuthValuePillar(
      icon: Icons.dashboard_customize_outlined,
      title: 'Instant Portfolio Control',
      description:
          'Manage properties, room photography, rates, and availability from one console.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isSplitDesktop = constraints.maxWidth >= 900;

          if (isSplitDesktop) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // Left Deep Obsidian-Pine Brand Panel (flex: 5)
                Expanded(
                  flex: 5,
                  child: _DesktopBrandPanel(
                    eyebrow: eyebrow,
                    statement: brandStatement,
                    subtitle: brandSubtitle,
                    pillars: _pillars,
                    onBackToHome: onBackToHome,
                  ),
                ),

                // Right Warm-Alabaster Ivory Form Panel (flex: 6)
                Expanded(
                  flex: 6,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: AppColors.surfaceElevated,
                      border: Border(
                        left: BorderSide(color: AppColors.border),
                      ),
                    ),
                    child: SafeArea(
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 36,
                            vertical: 40,
                          ),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: formMaxWidth),
                            child: formContent,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          // Mobile / Tablet: Compact Obsidian-Pine Top Header + Crisp White Card
          final mobile = isMobileWidth(constraints.maxWidth);
          return SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _MobileEditorialHeader(
                    eyebrow: eyebrow,
                    statement: brandStatement,
                    onBackToHome: onBackToHome,
                    mobile: mobile,
                  ),
                  Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: formMaxWidth + 64,
                      ),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          mobile ? 16 : 24,
                          mobile ? 20 : 28,
                          mobile ? 16 : 24,
                          32,
                        ),
                        child: Container(
                          padding: EdgeInsets.all(mobile ? 20 : 28),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                            boxShadow: AppShadows.card,
                          ),
                          child: formContent,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DesktopBrandPanel extends StatelessWidget {
  const _DesktopBrandPanel({
    required this.eyebrow,
    required this.statement,
    required this.subtitle,
    required this.pillars,
    required this.onBackToHome,
  });

  final String eyebrow;
  final String statement;
  final String subtitle;
  final List<_AuthValuePillar> pillars;
  final VoidCallback onBackToHome;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  Color(0xFF0B2425),
                  AppColors.darkSurface,
                  AppColors.primary,
                ],
                stops: <double>[0.0, 0.52, 1.0],
              ),
            ),
          ),
          const IgnorePointer(
            child: CustomPaint(
              painter: _AuthArchitecturalGridPainter(),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 42,
                    vertical: 34,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: (constraints.maxHeight - 68).clamp(0, 4000),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        // Top Monogram + Back to Home Pill
                        Wrap(
                          spacing: 14,
                          runSpacing: 12,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            const _AuthBrandMark(),
                            _BackToHomePill(onPressed: onBackToHome),
                          ],
                        ),

                        // Center Editorial Statement + Value Pillars
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 36),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Container(
                                    width: 22,
                                    height: 2,
                                    color: AppColors.secondary,
                                  ),
                                  const SizedBox(width: 10),
                                  Flexible(
                                    child: Text(
                                      eyebrow,
                                      style: AppTypography.mono(
                                        11,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.secondaryLight
                                            .withValues(alpha: 0.92),
                                        letterSpacing: 1.3,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),
                              Text(
                                statement,
                                style: AppTypography.display(
                                  36,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.scaffoldBackground,
                                  height: 1.12,
                                  letterSpacing: -0.8,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                subtitle,
                                style: TextStyle(
                                  fontFamily: AppTypography.bodyFamily,
                                  fontSize: 15,
                                  color: Colors.white.withValues(alpha: 0.72),
                                  height: 1.55,
                                ),
                              ),
                              const SizedBox(height: 30),
                              Divider(
                                color: Colors.white.withValues(alpha: 0.14),
                                height: 1,
                              ),
                              const SizedBox(height: 26),
                              for (int i = 0; i < pillars.length; i++) ...<Widget>[
                                _ValuePillarRow(pillar: pillars[i]),
                                if (i < pillars.length - 1)
                                  const SizedBox(height: 18),
                              ],
                            ],
                          ),
                        ),

                        // Bottom Architectural Stamp
                        Text(
                          'BH FINDER  •  ARCHITECTURAL PROPERTY INTELLIGENCE',
                          style: AppTypography.mono(
                            10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.darkTextMuted,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileEditorialHeader extends StatelessWidget {
  const _MobileEditorialHeader({
    required this.eyebrow,
    required this.statement,
    required this.onBackToHome,
    required this.mobile,
  });

  final String eyebrow;
  final String statement;
  final VoidCallback onBackToHome;
  final bool mobile;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Stack(
        children: <Widget>[
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    Color(0xFF0B2425),
                    AppColors.darkSurface,
                    AppColors.primary,
                  ],
                ),
              ),
            ),
          ),
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _AuthArchitecturalGridPainter(),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                mobile ? 18 : 28,
                18,
                mobile ? 18 : 28,
                22,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        const _AuthBrandMark(compact: true),
                        _BackToHomePill(onPressed: onBackToHome, compact: true),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 16,
                        height: 2,
                        color: AppColors.secondary,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          eyebrow,
                          style: AppTypography.mono(
                            10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.secondaryLight
                                .withValues(alpha: 0.90),
                            letterSpacing: 1.1,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    statement,
                    style: AppTypography.display(
                      mobile ? 22 : 26,
                      fontWeight: FontWeight.w600,
                      color: AppColors.scaffoldBackground,
                      height: 1.16,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthBrandMark extends StatelessWidget {
  const _AuthBrandMark({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 34.0 : 38.0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.22),
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  'BH',
                  style: AppTypography.display(
                    compact ? 13 : 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.scaffoldBackground,
                    height: 1.0,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              Positioned(
                bottom: 5.5,
                child: Container(
                  width: 13,
                  height: 2,
                  decoration: BoxDecoration(
                    color: AppColors.secondary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'BH FINDER',
          style: AppTypography.display(
            compact ? 16 : 18,
            fontWeight: FontWeight.w700,
            color: AppColors.scaffoldBackground,
            height: 1.05,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }
}

class _BackToHomePill extends StatelessWidget {
  const _BackToHomePill({
    required this.onPressed,
    this.compact = false,
  });

  final VoidCallback onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.scaffoldBackground,
        backgroundColor: Colors.white.withValues(alpha: 0.08),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 14,
          vertical: compact ? 8 : 10,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.20)),
        ),
        textStyle: TextStyle(
          fontFamily: AppTypography.bodyFamily,
          fontSize: compact ? 12.5 : 13,
          fontWeight: FontWeight.w600,
        ),
      ),
      icon: const Icon(Icons.arrow_back_rounded, size: 15),
      label: const Text('Back to Home'),
    );
  }
}

class _AuthValuePillar {
  const _AuthValuePillar({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;
}

class _ValuePillarRow extends StatelessWidget {
  const _ValuePillarRow({required this.pillar});

  final _AuthValuePillar pillar;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
          ),
          child: Icon(
            pillar.icon,
            color: const Color(0xFFE79B7D),
            size: 19,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                pillar.title,
                style: const TextStyle(
                  fontFamily: AppTypography.bodyFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.scaffoldBackground,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                pillar.description,
                style: TextStyle(
                  fontFamily: AppTypography.bodyFamily,
                  fontSize: 12.8,
                  color: Colors.white.withValues(alpha: 0.74),
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AuthArchitecturalGridPainter extends CustomPainter {
  const _AuthArchitecturalGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.045)
      ..strokeWidth = 1.0;

    const double step = 44.0;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Faint burnished terracotta architectural diagonal rule
    final diagonalPaint = Paint()
      ..color = AppColors.secondary.withValues(alpha: 0.28)
      ..strokeWidth = 1.2;

    canvas.drawLine(
      Offset(size.width * 0.62, 0),
      Offset(size.width, size.height * 0.36),
      diagonalPaint,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.78),
      Offset(size.width * 0.28, size.height),
      diagonalPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Refined crimson-hairline server/session error banner shared by Login and
/// Register screens.
class AuthErrorBanner extends StatelessWidget {
  const AuthErrorBanner({
    super.key,
    required this.message,
    required this.fieldErrors,
    this.maxDetails = 3,
  });

  final String message;
  final Map<String, List<String>> fieldErrors;
  final int maxDetails;

  @override
  Widget build(BuildContext context) {
    final extraDetails = <String>[];
    for (final list in fieldErrors.values) {
      for (final err in list) {
        if (!message.toLowerCase().contains(err.toLowerCase()) &&
            !extraDetails.contains(err)) {
          extraDetails.add(err);
        }
      }
    }

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.dangerLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.38)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.error_outline_rounded,
              color: AppColors.dangerDark,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  message,
                  style: const TextStyle(
                    fontFamily: AppTypography.bodyFamily,
                    color: AppColors.dangerDark,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
                for (final detail in extraDetails.take(maxDetails)) ...<Widget>[
                  const SizedBox(height: 3),
                  Text(
                    '• $detail',
                    style: const TextStyle(
                      fontFamily: AppTypography.bodyFamily,
                      color: AppColors.dangerDark,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
