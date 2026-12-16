import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/auth/auth_provider.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ProviderScope(
      child: BhFinderApp(),
    ),
  );
}

/// Root Flutter Web application wired to Riverpod [authProvider] and [appRouterProvider].
class BhFinderApp extends ConsumerStatefulWidget {
  const BhFinderApp({
    super.key,
    this.autoHydrate = true,
  });

  /// Automatically hydrates persisted Sanctum credentials once on startup
  /// when [authProvider] begins in [AuthStatus.initial].
  final bool autoHydrate;

  @override
  ConsumerState<BhFinderApp> createState() => _BhFinderAppState();
}

class _BhFinderAppState extends ConsumerState<BhFinderApp> {
  bool _hydratedOnce = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _hydratedOnce) return;
      _hydratedOnce = true;
      if (widget.autoHydrate && ref.read(authProvider).isInitial) {
        ref.read(authProvider.notifier).hydrate();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'BH FINDER',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }
}
