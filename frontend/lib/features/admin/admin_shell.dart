import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/portal_shell.dart';

/// Persistent responsive obsidian-pine sidebar shell for the BH FINDER Admin Portal (`/admin/*`).
///
/// Wraps [PortalShell] with Admin navigation items, dynamic editorial page headers,
/// Public Site shortcut, and Sanctum logout redirect to `/login`.
class AdminShell extends ConsumerWidget {
  const AdminShell({
    super.key,
    required this.child,
    this.currentPath,
    this.pageTitle,
    this.pageSubtitle,
    this.actions = const <Widget>[],
  });

  final Widget child;
  final String? currentPath;
  final String? pageTitle;
  final String? pageSubtitle;
  final List<Widget> actions;

  static const List<PortalNavItem> adminNavItems = <PortalNavItem>[
    PortalNavItem(
      label: 'Dashboard',
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard_rounded,
      route: '/admin/dashboard',
    ),
    PortalNavItem(
      label: 'Boarding Houses',
      icon: Icons.home_work_outlined,
      activeIcon: Icons.home_work_rounded,
      route: '/admin/boarding-houses',
    ),
    PortalNavItem(
      label: 'All Rooms',
      icon: Icons.meeting_room_outlined,
      activeIcon: Icons.meeting_room_rounded,
      route: '/admin/rooms',
    ),
    PortalNavItem(
      label: 'Owners',
      icon: Icons.people_outline_rounded,
      activeIcon: Icons.people_rounded,
      route: '/admin/owners',
    ),
    PortalNavItem(
      label: 'AI Models',
      icon: Icons.psychology_outlined,
      activeIcon: Icons.psychology_rounded,
      route: '/admin/ai-models',
    ),
    PortalNavItem(
      label: 'My Profile',
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      route: '/admin/profile',
    ),
  ];

  String _resolvePath(BuildContext context) {
    if (currentPath != null && currentPath!.isNotEmpty) {
      return currentPath!;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      return router.routerDelegate.currentConfiguration.uri.path;
    }
    return '/admin/dashboard';
  }

  ({String title, String subtitle}) _resolveHeaderMeta(String path) {
    if (path.startsWith('/admin/ai-models')) {
      return (
        title: 'AI Pricing Models',
        subtitle: 'Train city & tiered models, inspect weights and run logs',
      );
    }
    if (path.startsWith('/admin/owners')) {
      return (
        title: 'Registered Owners',
        subtitle: 'Directory of boarding house owners and portfolio totals',
      );
    }
    if (path == '/admin/boarding-houses/new') {
      return (
        title: 'Add Boarding House',
        subtitle: 'Register a property, assign ownership, and pin coordinates',
      );
    }
    if (RegExp(r'^/admin/boarding-houses/\d+/edit$').hasMatch(path)) {
      return (
        title: 'Edit Boarding House',
        subtitle: 'Update property details, owner assignment, and map pin',
      );
    }
    if (RegExp(r'^/admin/boarding-houses/\d+/rooms/new$').hasMatch(path)) {
      return (
        title: 'Add Room',
        subtitle: 'Create a room listing with amenities and photo',
      );
    }
    if (RegExp(r'^/admin/boarding-houses/\d+/rooms$').hasMatch(path)) {
      return (
        title: 'Property Rooms',
        subtitle: 'Manage rooms, pricing, availability, and AI tiers',
      );
    }
    if (path.startsWith('/admin/boarding-houses')) {
      return (
        title: 'Boarding Houses',
        subtitle: 'Oversee all properties across cities and owners',
      );
    }
    if (RegExp(r'^/admin/rooms/\d+/edit$').hasMatch(path)) {
      return (
        title: 'Edit Room',
        subtitle: 'Update room details, photo, and trigger AI tier classification',
      );
    }
    if (path.startsWith('/admin/rooms')) {
      return (
        title: 'All Rooms',
        subtitle: 'Platform-wide room directory with search and status filters',
      );
    }
    if (path.startsWith('/admin/profile')) {
      return (
        title: 'Account Profile',
        subtitle: 'Manage your administrator details, contact info, and password',
      );
    }
    return (
      title: 'Admin Dashboard',
      subtitle: 'Platform metrics, inventory health, and AI pricing overview',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activePath = _resolvePath(context);
    final meta = _resolveHeaderMeta(activePath);
    final desktop = isDesktop(context);

    final headerActions = <Widget>[
      ...actions,
      if (desktop)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: AppColors.secondary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              const Icon(
                Icons.admin_panel_settings_outlined,
                size: 15,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              const Text(
                'Administrator',
                style: TextStyle(
                  fontFamily: AppTypography.bodyFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
    ];

    return PortalShell(
      portalTitle: 'BH FINDER',
      portalSubtitle: 'Admin Portal',
      navItems: adminNavItems,
      currentPath: activePath,
      pageTitle: pageTitle ?? meta.title,
      pageSubtitle: pageSubtitle ?? meta.subtitle,
      actions: headerActions,
      child: child,
    );
  }
}
