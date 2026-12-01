import 'package:go_router/go_router.dart';

import '../ui/core/group_nav_bar.dart';
import '../ui/core/preview_screen.dart';

// Temporary routes for the shared widget preview. Replaced in #4.
final router = GoRouter(
  initialLocation: '/groups/demo/session',
  routes: [
    GoRoute(
      path: '/groups/:gid/session',
      builder: (context, state) => const PreviewScreen(tab: GroupTab.session),
    ),
    GoRoute(
      path: '/groups/:gid/ranks',
      builder: (context, state) => const PreviewScreen(tab: GroupTab.ranks),
    ),
    GoRoute(
      path: '/groups/:gid/players/:uid',
      builder: (context, state) => const PreviewScreen(tab: GroupTab.profile),
    ),
  ],
);
