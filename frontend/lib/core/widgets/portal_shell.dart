import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_provider.dart';
import '../models/user_model.dart';
import '../theme/app_theme.dart';

/// Descriptor for a single navigation link inside [PortalShell].
class PortalNavItem {
  const PortalNavItem({
    required this.label,
    required this.icon,
    required this.route,
    this.activeIcon,
    this.matchPrefixes = const <String>[],
  });

  final String label;
  final IconData icon;
  final IconData? activeIcon;
  final String route;

  /// Additional route prefixes that should highlight this item as active.
  final List<String> matchPrefixes;

  bool isActiveFor(String currentPath) {
    if (currentPath == route) return true;
    if (route != '/' && currentPath.startsWith('$route/')) return true;
    for (final prefix in matchPrefixes) {
      if (currentPath == prefix || currentPath.startsWith('$prefix/')) {
        return true;
      }
    }
    return false;
  }
}

/// Responsive executive obsidian-pine sidebar shell shared by Owner Portal
/// and Admin Portal.
///
/// Renders a fixed 248px sidebar on desktop (`>= 1100px`) and a collapsible
/// Drawer on tablet/mobile breakpoints.
class PortalShell extends ConsumerWidget {
  const PortalShell({
    super.key,
    required this.portalTitle,
    required this.navItems,
    required this.child,
    this.pageTitle,
    this.pageSubtitle,
    this.portalSubtitle = 'Portal',
    this.currentPath,
    this.actions = const <Widget>[],
    this.onNavigate,
  });

  final String portalTitle;
  final String portalSubtitle;
  final List<PortalNavItem> navItems;
  final Widget child;
  final String? pageTitle;
  final String? pageSubtitle;
  final String? currentPath;
  final List<Widget> actions;
  final ValueChanged<String>? onNavigate;

  static const double sidebarWidth = 248.0;

  String _activePath(BuildContext context) {
    if (currentPath != null) return currentPath!;
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      return router.routerDelegate.currentConfiguration.uri.path;
    }
    return '';
  }

  void _go(
    BuildContext navContext,
    String route, {
    bool closeDrawer = false,
  }) {
    if (closeDrawer) {
      Scaffold.maybeOf(navContext)?.closeDrawer();
    }
    if (onNavigate != null) {
      onNavigate!(route);
      return;
    }
    GoRouter.maybeOf(navContext)?.go(route);
  }

  Future<void> _handleLogout(
    BuildContext shellContext,
    BuildContext sidebarContext,
    WidgetRef ref,
  ) async {
    Scaffold.maybeOf(sidebarContext)?.closeDrawer();
    await ref.read(authProvider.notifier).logout();
    if (shellContext.mounted) {
      _go(shellContext, '/login');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final desktop = isDesktop(context);
    final activePath = _activePath(context);

    final sidebar = _PortalSidebarContent(
      portalTitle: portalTitle,
      portalSubtitle: portalSubtitle,
      navItems: navItems,
      activePath: activePath,
      auth: auth,
      onSelectRoute: (sidebarContext, route) =>
          _go(sidebarContext, route, closeDrawer: !desktop),
      onPublicSite: (sidebarContext) =>
          _go(sidebarContext, '/', closeDrawer: !desktop),
      onLogout: (sidebarContext) => _handleLogout(context, sidebarContext, ref),
    );

    if (desktop) {
      return Scaffold(
        backgroundColor: AppColors.scaffoldBackground,
        body: Row(
          children: <Widget>[
            SizedBox(width: sidebarWidth, child: sidebar),
            Expanded(
              child: Column(
                children: <Widget>[
                  if (pageTitle != null || actions.isNotEmpty)
                    _DesktopHeaderBar(
                      title: pageTitle ?? portalTitle,
                      subtitle: pageSubtitle,
                      actions: actions,
                    ),
                  Expanded(child: child),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceElevated,
        foregroundColor: AppColors.primary,
        titleSpacing: 4,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              pageTitle ?? portalTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.display(
                17,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                height: 1.15,
              ),
            ),
            if (pageSubtitle != null && pageSubtitle!.isNotEmpty)
              Text(
                pageSubtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w400,
                ),
              ),
          ],
        ),
        actions: actions,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      drawer: Drawer(
        width: sidebarWidth + 12,
        backgroundColor: AppColors.darkSurface,
        elevation: 0,
        child: sidebar,
      ),
      body: child,
    );
  }
}

class _DesktopHeaderBar extends StatelessWidget {
  const _DesktopHeaderBar({
    required this.title,
    this.subtitle,
    this.actions = const <Widget>[],
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: const BoxDecoration(
        color: AppColors.surfaceElevated,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.display(
                    21,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    height: 1.18,
                  ),
                ),
                if (subtitle != null && subtitle!.trim().isNotEmpty) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (actions.isNotEmpty) ...<Widget>[
            const SizedBox(width: 16),
            Wrap(
              spacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: actions,
            ),
          ],
        ],
      ),
    );
  }
}

class _PortalSidebarContent extends StatelessWidget {
  const _PortalSidebarContent({
    required this.portalTitle,
    required this.portalSubtitle,
    required this.navItems,
    required this.activePath,
    required this.auth,
    required this.onSelectRoute,
    required this.onPublicSite,
    required this.onLogout,
  });

  final String portalTitle;
  final String portalSubtitle;
  final List<PortalNavItem> navItems;
  final String activePath;
  final AuthState auth;
  final void Function(BuildContext sidebarContext, String route) onSelectRoute;
  final void Function(BuildContext sidebarContext) onPublicSite;
  final void Function(BuildContext sidebarContext) onLogout;

  static const Color _ivoryText = Color(0xFFF6F4EF);
  static const Color _inactiveText = AppColors.darkTextMuted;
  static const Color _sectionLabel = AppColors.darkSectionLabel;
  static const Color _terracottaSoft = AppColors.darkAccentWarm;

  @override
  Widget build(BuildContext context) {
    final user = auth.user;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.darkSurface,
        border: Border(
          right: BorderSide(color: AppColors.darkSurfaceDeep),
        ),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // Executive architectural brand header
            Container(
              padding: const EdgeInsets.fromLTRB(18, 22, 18, 20),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: Colors.white.withValues(alpha: 0.07),
                  ),
                ),
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.pineTint,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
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
                              14,
                              fontWeight: FontWeight.w700,
                              color: _ivoryText,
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
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          portalTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.display(
                            16,
                            fontWeight: FontWeight.w700,
                            color: _ivoryText,
                            height: 1.1,
                            letterSpacing: 0.25,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.secondary.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(
                              color: AppColors.secondary.withValues(alpha: 0.36),
                            ),
                          ),
                          child: Text(
                            portalSubtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _terracottaSoft,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.65,
                              height: 1.1,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Navigation section eyebrow + links
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Text(
                'WORKSPACE',
                style: TextStyle(
                  fontFamily: AppTypography.bodyFamily,
                  color: _sectionLabel,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                ),
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(12, 2, 12, 16),
                itemCount: navItems.length,
                separatorBuilder: (context, index) => const SizedBox(height: 3),
                itemBuilder: (context, index) {
                  final item = navItems[index];
                  final active = item.isActiveFor(activePath);
                  return _SidebarNavTile(
                    item: item,
                    active: active,
                    ivoryText: _ivoryText,
                    inactiveText: _inactiveText,
                    onTap: () => onSelectRoute(context, item.route),
                  );
                },
              ),
            ),

            // Bottom anchored account card + Public Site + Logout
            Container(
              padding: const EdgeInsets.fromLTRB(12, 14, 12, 16),
              decoration: BoxDecoration(
                color: AppColors.darkSurfaceDeep,
                border: Border(
                  top: BorderSide(
                    color: Colors.white.withValues(alpha: 0.07),
                  ),
                ),
              ),
              child: Column(
                children: <Widget>[
                  if (user != null) ...<Widget>[
                    _SidebarAccountCard(
                      user: user,
                      active: activePath ==
                          (user.isAdmin ? '/admin/profile' : '/owner/profile'),
                      ivoryText: _ivoryText,
                      inactiveText: _inactiveText,
                      onTap: () => onSelectRoute(
                        context,
                        user.isAdmin ? '/admin/profile' : '/owner/profile',
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  _SidebarFooterAction(
                    icon: Icons.public_rounded,
                    label: 'Public Site',
                    color: _inactiveText,
                    hoverColor: _ivoryText,
                    onTap: () => onPublicSite(context),
                  ),
                  const SizedBox(height: 3),
                  _SidebarFooterAction(
                    icon: Icons.logout_rounded,
                    label: 'Logout',
                    color: const Color(0xFFE79595),
                    hoverColor: const Color(0xFFF6C2C2),
                    onTap: () => onLogout(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarNavTile extends StatefulWidget {
  const _SidebarNavTile({
    required this.item,
    required this.active,
    required this.ivoryText,
    required this.inactiveText,
    required this.onTap,
  });

  final PortalNavItem item;
  final bool active;
  final Color ivoryText;
  final Color inactiveText;
  final VoidCallback onTap;

  @override
  State<_SidebarNavTile> createState() => _SidebarNavTileState();
}

class _SidebarNavTileState extends State<_SidebarNavTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.active;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(10),
          splashColor: Colors.white.withValues(alpha: 0.06),
          highlightColor: Colors.transparent,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            height: 42,
            decoration: BoxDecoration(
              color: active
                  ? AppColors.pineTint
                  : (_hovered
                      ? Colors.white.withValues(alpha: 0.045)
                      : Colors.transparent),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: <Widget>[
                // 3px burnished terracotta active left rail
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 3,
                  height: active ? 22 : 0,
                  margin: const EdgeInsets.only(left: 2),
                  decoration: BoxDecoration(
                    color: AppColors.secondary,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(width: 11),
                Icon(
                  active
                      ? (widget.item.activeIcon ?? widget.item.icon)
                      : widget.item.icon,
                  size: 18.5,
                  color: active
                      ? widget.ivoryText
                      : (_hovered
                          ? widget.ivoryText.withValues(alpha: 0.85)
                          : widget.inactiveText),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    widget.item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: active
                          ? widget.ivoryText
                          : (_hovered
                              ? widget.ivoryText.withValues(alpha: 0.9)
                              : widget.inactiveText),
                      fontSize: 13.5,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                      letterSpacing: 0.05,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarAccountCard extends StatefulWidget {
  const _SidebarAccountCard({
    required this.user,
    required this.active,
    required this.ivoryText,
    required this.inactiveText,
    required this.onTap,
  });

  final UserModel user;
  final bool active;
  final Color ivoryText;
  final Color inactiveText;
  final VoidCallback onTap;

  @override
  State<_SidebarAccountCard> createState() => _SidebarAccountCardState();
}

class _SidebarAccountCardState extends State<_SidebarAccountCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final highlighted = widget.active || _hovered;

    return Tooltip(
      message: 'Edit Profile',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Material(
          color: highlighted ? AppColors.pineTint : AppColors.darkSurface,
          borderRadius: BorderRadius.circular(11),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(11),
            splashColor: Colors.white.withValues(alpha: 0.08),
            highlightColor: Colors.transparent,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOut,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: widget.active
                      ? AppColors.secondary.withValues(alpha: 0.55)
                      : (_hovered
                          ? Colors.white.withValues(alpha: 0.16)
                          : Colors.white.withValues(alpha: 0.08)),
                ),
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.secondary.withValues(alpha: 0.55),
                        width: 1.3,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      widget.user.initials,
                      style: TextStyle(
                        color: widget.ivoryText,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          widget.user.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: widget.ivoryText,
                            fontSize: 12.8,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          widget.user.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: widget.inactiveText,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.edit_outlined,
                    size: 15,
                    color: highlighted
                        ? AppColors.darkAccentWarm
                        : widget.inactiveText,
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

class _SidebarFooterAction extends StatefulWidget {
  const _SidebarFooterAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.hoverColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color hoverColor;
  final VoidCallback onTap;

  @override
  State<_SidebarFooterAction> createState() => _SidebarFooterActionState();
}

class _SidebarFooterActionState extends State<_SidebarFooterAction> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = _hovered ? widget.hoverColor : widget.color;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Material(
        color: _hovered
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(9),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8.5),
            child: Row(
              children: <Widget>[
                Icon(widget.icon, size: 17, color: effectiveColor),
                const SizedBox(width: 10),
                Text(
                  widget.label,
                  style: TextStyle(
                    color: effectiveColor,
                    fontSize: 12.8,
                    fontWeight: FontWeight.w600,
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
