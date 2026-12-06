import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:perf_engine/perf_engine.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:darbogaz/features/advisor/advisor_page.dart';
import 'package:darbogaz/features/analysis/fps_detail_page.dart';
import 'package:darbogaz/core/router/tab_back.dart';
import 'package:darbogaz/features/cart/cart_page.dart';
import 'package:darbogaz/features/onboarding/onboarding_page.dart';
import 'package:darbogaz/core/devices.dart';
import 'package:darbogaz/core/widgets/app_controls.dart';
import 'package:darbogaz/features/sandbox/sandbox_page.dart';
import 'package:darbogaz/features/device/device_page.dart';
import 'package:darbogaz/features/builder/part_picker_page.dart';
import 'package:darbogaz/features/builder/prebuilt_picker_page.dart';
import 'package:darbogaz/features/compare/compare_page.dart';
import 'package:darbogaz/features/detect/detect_page.dart';
import 'package:darbogaz/features/home/home_page.dart';
import 'package:darbogaz/features/more/more_page.dart';
import 'package:darbogaz/features/performance/karne_page.dart';
import 'package:darbogaz/features/performance/performance_page.dart';
import 'package:darbogaz/features/phone/phone_picker_page.dart';
import 'package:darbogaz/features/prices/prices_page.dart';
import 'package:darbogaz/features/prices/scanner_page.dart';
import 'package:darbogaz/features/profile/about_page.dart';
import 'package:darbogaz/features/profile/profile_page.dart';
import 'package:darbogaz/features/splash/splash_page.dart';
import 'package:darbogaz/features/watch/watch_pages.dart';

final _rootKey = GlobalKey<NavigatorState>();

/// Full-screen routes on the root navigator (over the tab bar).
GoRoute _page(String path, Widget Function(GoRouterState s) build) => GoRoute(
  path: path,
  parentNavigatorKey: _rootKey,
  builder: (_, state) => build(state),
);

bool _returns(GoRouterState s) => s.uri.queryParameters['mode'] == 'return';

GoRouter createRouter() => GoRouter(
  navigatorKey: _rootKey,
  initialLocation: '/splash',
  routes: [
    // Everyone lands on Ana Sayfa; the website asks about detection there.
    // First launch shows the welcome tour; later launches go straight on.
    _page(
      '/splash',
      (_) => Consumer(
        builder: (_, ref, _) =>
            SplashPage(next: onboardingDone(ref) ? homeRoute() : '/welcome'),
      ),
    ),
    _page('/welcome', (_) => const OnboardingPage()),
    _page(
      '/detect',
      (s) => DetectPage(initialCode: s.uri.queryParameters['hw']),
    ),
    _page('/profile', (_) => const ProfilePage()),
    _page('/about', (_) => const AboutPage()),
    // Old device editor addresses open the matching Cihazlarım section.
    GoRoute(
      path: '/devices/:kind',
      redirect: (_, s) => '/devices?kind=${s.pathParameters['kind']}',
    ),
    GoRoute(
      path: '/pick/part/:category',
      parentNavigatorKey: _rootKey,
      redirect: (_, s) => _categoryFrom(s) == null ? '/home' : null,
      builder: (_, s) => PartPickerPage(
        category: _categoryFrom(s)!,
        returnMode: _returns(s),
        against: s.uri.queryParameters['for'],
      ),
    ),
    _page(
      '/pick/phone',
      (s) => PhonePickerPage(mode: s.uri.queryParameters['mode']),
    ),
    _page('/pick/watch', (s) => WatchPickerPage(returnMode: _returns(s))),
    _page('/pick/prebuilt', (s) => PrebuiltPickerPage(returnMode: _returns(s))),
    _page('/advisor', (_) => const AdvisorPage()),
    _page('/compare', (_) => const ComparePage()),
    _page('/try', (_) => const TryPage()),
    _page(kKarneDetailsPath, (_) => const KarneDetailsPage()),
    _page(
      '/analysis/detail',
      (s) => FpsDetailPage(
        gameId: s.uri.queryParameters['game'],
        fromSandbox: s.uri.queryParameters['src'] == 'sandbox',
      ),
    ),
    _page(
      '/cart',
      (s) => CartPage(fromSandbox: s.uri.queryParameters['src'] == 'sandbox'),
    ),
    _page(
      '/sandbox',
      (s) => SandboxPage(
        initialTab: s.uri.queryParameters['tab'],
        startCompare: s.uri.queryParameters['compare'] == '1',
      ),
    ),
    // Older addresses (bookmarks, shared links).
    GoRoute(path: '/build', redirect: (_, _) => '/home'),
    GoRoute(path: '/device', redirect: (_, _) => '/home'),
    GoRoute(path: '/performance', redirect: (_, _) => '/analysis'),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => _Shell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [GoRoute(path: '/home', builder: (_, _) => const HomePage())],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/devices',
              builder: (_, state) => DevicesPage(
                initialKind: _kindNamed(state.uri.queryParameters['kind']),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/analysis', builder: (_, _) => const KarnePage()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/prices',
              builder: (_, state) => PricesPage(
                initialQuery: state.uri.queryParameters['q'] ?? '',
              ),
              routes: [
                GoRoute(
                  path: 'scan',
                  parentNavigatorKey: _rootKey,
                  builder: (_, _) => const ScannerPage(),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/more', builder: (_, _) => const MorePage())],
        ),
      ],
    ),
  ],
);

DeviceKind? _kindNamed(String? name) {
  for (final k in DeviceKind.values) {
    if (k.name == name) return k;
  }
  return null;
}

/// Validates the path parameter against known categories (deep-link safe).
PartCategory? _categoryFrom(GoRouterState state) {
  final name = state.pathParameters['category'];
  for (final c in PartCategory.values) {
    if (c.name == name) return c;
  }
  return null;
}

class _Shell extends StatelessWidget {
  const _Shell({required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: TabBackScope(shell: shell, child: shell),
    bottomNavigationBar: AppBottomBar(
      tabs: kAppTabs,
      currentIndex: shell.currentIndex,
      onTap: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
    ),
  );
}
