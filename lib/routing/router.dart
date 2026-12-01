import 'package:go_router/go_router.dart';

import '../ui/groups/widgets/create_join_screen.dart';
import '../ui/groups/widgets/group_settings_screen.dart';
import '../ui/groups/widgets/my_groups_screen.dart';
import '../ui/session/widgets/session_screen.dart';

final router = GoRouter(
  initialLocation: '/groups',
  routes: [
    GoRoute(
      path: '/groups',
      builder: (context, state) => const MyGroupsScreen(),
      routes: [
        GoRoute(
          path: 'new',
          builder: (context, state) => CreateJoinScreen(
            join: state.uri.queryParameters['mode'] == 'join',
          ),
        ),
        GoRoute(
          path: ':gid/session',
          builder: (context, state) =>
              SessionScreen(groupId: state.pathParameters['gid']!),
          routes: [
            GoRoute(
              path: 'settings',
              builder: (context, state) =>
                  GroupSettingsScreen(groupId: state.pathParameters['gid']!),
            ),
          ],
        ),
      ],
    ),
  ],
);
