import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/portal_shell.dart';

/// Persistent sidebar shell for all Owner Portal routes (`/owner/*`).
///
/// Wraps [PortalShell] with Owner navigation items (Dashboard, My Boarding Houses,
/// Pricing Insights, plus Public Site & Logout in the sidebar footer).
class OwnerShell extends ConsumerWidget {
  const OwnerShell({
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

  static const List<PortalNavItem> ownerNavItems = <PortalNavItem>[
    PortalNavItem(
      label: 'Dashboard',
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard_rounded,
      route: '/owner/dashboard',
    ),
    PortalNavItem(
      label: 'My Boarding Houses',
      icon: Icons.home_work_outlined,
      activeIcon: Icons.home_work_rounded,
      route: '/owner/boarding-houses',
      matchPrefixes: <String>['/owner/rooms'],
    ),
    PortalNavItem(
      label: 'Pricing Insights',
      icon: Icons.auto_awesome_outlined,
      activeIcon: Icons.auto_awesome_rounded,
      route: '/owner/pricing-insights',
    ),
    PortalNavItem(
      label: 'My Profile',
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      route: '/owner/profile',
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
    return '/owner/dashboard';
  }

  ({String title, String subtitle}) _resolveHeaderMeta(String path) {
    if (path == '/owner/dashboard') {
      return (
        title: 'Owner Dashboard',
        subtitle: 'Portfolio summary, occupancy metrics, and property operations',
      );
    }
    if (path == '/owner/boarding-houses/new') {
      return (
        title: 'Add Boarding House',
        subtitle: 'Register property details and pin exact map coordinates',
      );
    }
    if (RegExp(r'^/owner/boarding-houses/\d+/edit$').hasMatch(path)) {
      return (
        title: 'Edit Boarding House',
        subtitle: 'Update property profile, contact details, and map coordinates',
      );
    }
    if (RegExp(r'^/owner/boarding-houses/\d+/rooms/new$').hasMatch(path)) {
      return (
        title: 'Add New Room',
        subtitle: 'Configure room specifications, amenities, photo, and AI price preview',
      );
    }
    if (RegExp(r'^/owner/boarding-houses/\d+/rooms$').hasMatch(path)) {
      return (
        title: 'Manage Rooms',
        subtitle: 'Inspect availability, room tiers, and monthly rent for this property',
      );
    }
    if (RegExp(r'^/owner/rooms/\d+/edit$').hasMatch(path)) {
      return (
        title: 'Edit Room',
        subtitle: 'Adjust rent, amenities, availability status, or room photo',
      );
    }
    if (path.startsWith('/owner/boarding-houses')) {
      return (
        title: 'My Boarding Houses',
        subtitle: 'Manage listed properties, map pins, and room inventory',
      );
    }
    if (path.startsWith('/owner/pricing-insights')) {
      return (
        title: 'AI Pricing Insights',
        subtitle: 'Machine-learning rent benchmarks and 30-day local seeker demand',
      );
    }
    if (path.startsWith('/owner/profile')) {
      return (
        title: 'Account Profile',
        subtitle: 'Manage your personal details, contact number, and password',
      );
    }
    return (
      title: 'Owner Portal',
      subtitle: 'Manage your boarding houses and room inventory',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activePath = _resolvePath(context);
    final meta = _resolveHeaderMeta(activePath);

    return PortalShell(
      portalTitle: 'BH FINDER',
      portalSubtitle: 'Owner Portal',
      navItems: ownerNavItems,
      currentPath: activePath,
      pageTitle: pageTitle ?? meta.title,
      pageSubtitle: pageSubtitle ?? meta.subtitle,
      actions: actions,
      onNavigate: (route) {
        final router = GoRouter.maybeOf(context);
        if (router != null) {
          context.go(route);
        }
      },
      child: child,
    );
  }
}
