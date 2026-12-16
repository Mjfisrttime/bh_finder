import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_provider.dart';
import '../theme/app_theme.dart';
import 'state_views.dart';

/// Sticky architectural navigation bar for BH FINDER Web with responsive
/// mobile menu and role-aware actions (Guest / Owner / Admin).
class BrandNavbar extends ConsumerWidget implements PreferredSizeWidget {
  const BrandNavbar({
    super.key,
    this.currentPath,
    this.onNavigate,
    this.height = 70,
  });

  final String? currentPath;
  final ValueChanged<String>? onNavigate;
  final double height;

  @override
  Size get preferredSize => Size.fromHeight(height);

  String _activePath(BuildContext context) {
    if (currentPath != null) return currentPath!;
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      return router.routerDelegate.currentConfiguration.uri.path;
    }
    return '/';
  }

  void _go(BuildContext context, String route) {
    if (onNavigate != null) {
      onNavigate!(route);
      return;
    }
    GoRouter.maybeOf(context)?.go(route);
  }

  Future<void> _handleLogout(BuildContext context, WidgetRef ref) async {
    await ref.read(authProvider.notifier).logout();
    if (context.mounted) {
      _go(context, '/');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final activePath = _activePath(context);
    final width = MediaQuery.sizeOf(context).width;
    final mobile = isMobileWidth(width);
    final compactNav = width < 960;
    final compactUserPill = width < 1120;
    final showTagline = width >= 1140 && height >= 64;

    return Material(
      color: AppColors.surfaceElevated,
      elevation: 0,
      child: Container(
        height: height,
        decoration: const BoxDecoration(
          color: AppColors.surfaceElevated,
          border: Border(
            bottom: BorderSide(color: AppColors.border),
          ),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppBreakpoints.maxContentWidth,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: mobile ? 16 : (compactNav ? 24 : 28),
              ),
              child: Row(
                children: <Widget>[
                  _BrandLogo(
                    showTagline: showTagline,
                    compact: height < 66,
                    onTap: () => _go(context, '/'),
                  ),
                  if (!compactNav) ...<Widget>[
                    const SizedBox(width: 28),
                    Container(
                      width: 1,
                      height: 22,
                      color: AppColors.border,
                    ),
                    const SizedBox(width: 20),
                    _NavLinkButton(
                      label: 'Home',
                      active: activePath == '/' || activePath == '/search',
                      navbarHeight: height,
                      onTap: () => _go(context, '/'),
                    ),
                    const SizedBox(width: 8),
                    _NavLinkButton(
                      label: 'Map',
                      active: activePath.startsWith('/map'),
                      navbarHeight: height,
                      onTap: () => _go(context, '/map'),
                    ),
                  ],
                  const Spacer(),
                  if (compactNav)
                    _buildMobileMenu(context, ref, auth, activePath)
                  else
                    _buildDesktopActions(
                      context,
                      ref,
                      auth,
                      compactUserPill: compactUserPill,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopActions(
    BuildContext context,
    WidgetRef ref,
    AuthState auth, {
    required bool compactUserPill,
  }) {
    if (!auth.isAuthenticated || auth.user == null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          OutlinedButton(
            onPressed: () => _go(context, '/login'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              backgroundColor: AppColors.surface,
              side: const BorderSide(color: AppColors.borderStrong),
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              textStyle: const TextStyle(
                fontFamily: AppTypography.bodyFamily,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: const Text('Login'),
          ),
          const SizedBox(width: 10),
          GradientButton(
            label: 'Register',
            height: 40,
            borderRadius: 10,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            onPressed: () => _go(context, '/register'),
          ),
        ],
      );
    }

    final user = auth.user!;
    final isAdmin = user.isAdmin;
    final profileRoute = isAdmin ? '/admin/profile' : '/owner/profile';
    final portalRoute = isAdmin ? '/admin/dashboard' : '/owner/dashboard';
    final portalLabel = isAdmin ? 'Admin' : 'Dashboard';
    final portalIcon =
        isAdmin ? Icons.admin_panel_settings_rounded : Icons.dashboard_rounded;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Tooltip(
          message: 'Edit Account Profile',
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: Material(
              color: AppColors.surface,
              shape: const StadiumBorder(
                side: BorderSide(color: AppColors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _go(context, profileRoute),
                hoverColor: AppColors.surfaceMuted,
                splashColor: AppColors.primaryLight,
                child: Padding(
                  padding: compactUserPill
                      ? EdgeInsets.fromLTRB(5, 5, isAdmin ? 9 : 5, 5)
                      : const EdgeInsets.fromLTRB(6, 5, 12, 5),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.secondary.withValues(alpha: 0.45),
                            width: 1.2,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          user.initials,
                          style: const TextStyle(
                            color: AppColors.scaffoldBackground,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                      if (!compactUserPill) ...<Widget>[
                        const SizedBox(width: 9),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 135),
                          child: Text(
                            user.fullName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                      if (isAdmin) ...<Widget>[
                        const SizedBox(width: 7),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.secondaryLight,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: AppColors.secondary.withValues(alpha: 0.25),
                            ),
                          ),
                          child: const Text(
                            'ADMIN',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: AppColors.secondaryDark,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        GradientButton(
          label: portalLabel,
          icon: portalIcon,
          height: 40,
          borderRadius: 10,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          onPressed: () => _go(context, portalRoute),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          onPressed: () => _handleLogout(context, ref),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.textSecondary,
            backgroundColor: AppColors.surface,
            side: const BorderSide(color: AppColors.border),
            minimumSize: const Size(0, 40),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          icon: const Icon(Icons.logout_rounded, size: 16),
          label: const Text('Logout'),
        ),
      ],
    );
  }

  Widget _buildMobileMenu(
    BuildContext context,
    WidgetRef ref,
    AuthState auth,
    String activePath,
  ) {
    return PopupMenuButton<String>(
      tooltip: 'Navigation menu',
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      icon: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: const Icon(
          Icons.menu_rounded,
          color: AppColors.primary,
          size: 20,
        ),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      onSelected: (value) {
        if (value == '__logout__') {
          _handleLogout(context, ref);
        } else {
          _go(context, value);
        }
      },
      itemBuilder: (context) {
        final items = <PopupMenuEntry<String>>[
          PopupMenuItem<String>(
            value: '/',
            child: _MobileMenuItemRow(
              icon: Icons.home_outlined,
              label: 'Home',
              selected: activePath == '/',
            ),
          ),
          PopupMenuItem<String>(
            value: '/map',
            child: _MobileMenuItemRow(
              icon: Icons.map_outlined,
              label: 'Map Explorer',
              selected: activePath.startsWith('/map'),
            ),
          ),
          const PopupMenuDivider(),
        ];

        if (!auth.isAuthenticated || auth.user == null) {
          items.addAll(const <PopupMenuEntry<String>>[
            PopupMenuItem<String>(
              value: '/login',
              child: _MobileMenuItemRow(
                icon: Icons.login_rounded,
                label: 'Login',
              ),
            ),
            PopupMenuItem<String>(
              value: '/register',
              child: _MobileMenuItemRow(
                icon: Icons.person_add_alt_1_outlined,
                label: 'Register as Owner',
              ),
            ),
          ]);
        } else {
          final user = auth.user!;
          final isAdmin = user.isAdmin;
          items.addAll(<PopupMenuEntry<String>>[
            PopupMenuItem<String>(
              enabled: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    user.fullName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    user.email,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            PopupMenuItem<String>(
              value: isAdmin ? '/admin/dashboard' : '/owner/dashboard',
              child: _MobileMenuItemRow(
                icon: isAdmin
                    ? Icons.admin_panel_settings_outlined
                    : Icons.dashboard_outlined,
                label: isAdmin ? 'Admin Portal' : 'Owner Dashboard',
              ),
            ),
            PopupMenuItem<String>(
              value: isAdmin ? '/admin/profile' : '/owner/profile',
              child: _MobileMenuItemRow(
                icon: Icons.person_outline_rounded,
                label: 'My Profile',
                selected: activePath ==
                    (isAdmin ? '/admin/profile' : '/owner/profile'),
              ),
            ),
            const PopupMenuItem<String>(
              value: '__logout__',
              child: _MobileMenuItemRow(
                icon: Icons.logout_rounded,
                label: 'Logout',
                isDanger: true,
              ),
            ),
          ]);
        }

        return items;
      },
    );
  }
}

class _BrandLogo extends StatelessWidget {
  const _BrandLogo({
    required this.onTap,
    required this.showTagline,
    required this.compact,
  });

  final VoidCallback onTap;
  final bool showTagline;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final badgeSize = compact ? 34.0 : 38.0;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      hoverColor: AppColors.primaryLight.withValues(alpha: 0.45),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            // Bespoke architectural monogram mark
            Container(
              width: badgeSize,
              height: badgeSize,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: AppColors.primaryDark,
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
                    bottom: 6,
                    child: Container(
                      width: 14,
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
            const SizedBox(width: 11),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'BH FINDER',
                  style: AppTypography.display(
                    compact ? 16.5 : 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                    height: 1.05,
                    letterSpacing: 0.3,
                  ),
                ),
                if (showTagline) ...<Widget>[
                  const SizedBox(height: 2),
                  const Text(
                    'PROPERTY INTELLIGENCE',
                    style: TextStyle(
                      fontFamily: AppTypography.bodyFamily,
                      fontSize: 9.2,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.35,
                      color: AppColors.textMuted,
                      height: 1.0,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NavLinkButton extends StatefulWidget {
  const _NavLinkButton({
    required this.label,
    required this.active,
    required this.navbarHeight,
    required this.onTap,
  });

  final String label;
  final bool active;
  final double navbarHeight;
  final VoidCallback onTap;

  @override
  State<_NavLinkButton> createState() => _NavLinkButtonState();
}

class _NavLinkButtonState extends State<_NavLinkButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final highlighted = widget.active || _hovered;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: SizedBox(
          height: widget.navbarHeight - 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 160),
                  style: TextStyle(
                    fontFamily: AppTypography.bodyFamily,
                    fontSize: 14,
                    fontWeight:
                        widget.active ? FontWeight.w700 : FontWeight.w500,
                    color: widget.active
                        ? AppColors.primary
                        : (highlighted
                            ? AppColors.textPrimary
                            : AppColors.textSecondary),
                    letterSpacing: 0.1,
                  ),
                  child: Text(widget.label),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Center(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 170),
                      curve: Curves.easeOutCubic,
                      height: 2.5,
                      width: widget.active ? 34 : (_hovered ? 18 : 0),
                      decoration: BoxDecoration(
                        color: widget.active
                            ? AppColors.secondary
                            : AppColors.primary.withValues(alpha: 0.45),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(2),
                        ),
                      ),
                    ),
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

class _MobileMenuItemRow extends StatelessWidget {
  const _MobileMenuItemRow({
    required this.icon,
    required this.label,
    this.selected = false,
    this.isDanger = false,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    final color = isDanger
        ? AppColors.danger
        : (selected ? AppColors.primary : AppColors.textPrimary);
    return Row(
      children: <Widget>[
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 10),
        Text(
          label,
          style: TextStyle(
            fontFamily: AppTypography.bodyFamily,
            color: color,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
