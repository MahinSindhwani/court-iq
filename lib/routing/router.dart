import 'package:go_router/go_router.dart';

import '../ui/groups/widgets/create_join_screen.dart';
import '../ui/groups/widgets/group_settings_screen.dart';
import '../ui/groups/widgets/my_groups_screen.dart';
import '../ui/head_to_head/widgets/head_to_head_screen.dart';
import '../ui/match/widgets/match_result_screen.dart';
import '../ui/profile/view_models/profile_view_model.dart';
import '../ui/profile/widgets/profile_screen.dart';
import '../ui/profile/widgets/recent_matches_screen.dart';
import '../ui/ranks/widgets/leaderboard_screen.dart';
import '../ui/record/widgets/record_match_screen.dart';
import '../ui/session/widgets/session_screen.dart';
import '../ui/stakes/widgets/stakes_screen.dart';
import '../ui/teams/widgets/team_maker_screen.dart';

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
            GoRoute(
              path: 'teams',
              builder: (context, state) =>
                  TeamMakerScreen(groupId: state.pathParameters['gid']!),
              routes: [
                GoRoute(
                  path: 'record',
                  builder: (context, state) =>
                      RecordMatchScreen(groupId: state.pathParameters['gid']!),
                ),
              ],
            ),
            _matchRoutes((gid, _) => '/groups/$gid/session'),
          ],
        ),
        GoRoute(
          path: ':gid/leaderboard',
          builder: (context, state) =>
              LeaderboardScreen(groupId: state.pathParameters['gid']!),
          routes: [
            // Another player's profile, under the leaderboard so its tab
            // stays selected and Back returns to it.
            GoRoute(
              path: 'players/:uid',
              builder: (context, state) => ProfileScreen(
                groupId: state.pathParameters['gid']!,
                uid: state.pathParameters['uid']!,
              ),
              routes: _profileRoutes(),
            ),
          ],
        ),
        GoRoute(
          path: ':gid/profile',
          builder: (context, state) =>
              ProfileScreen(groupId: state.pathParameters['gid']!),
          routes: [
            ..._profileRoutes(),
            GoRoute(
              path: 'stakes',
              builder: (context, state) =>
                  StakesScreen(groupId: state.pathParameters['gid']!),
            ),
          ],
        ),
      ],
    ),
  ],
);

/// Recent matches and Head-to-head, under a profile: yours without a `uid`,
/// anyone else's with one. A match opened from the list returns to it.
List<GoRoute> _profileRoutes() => [
  GoRoute(
    path: 'matches',
    builder: (context, state) => RecentMatchesScreen(
      groupId: state.pathParameters['gid']!,
      uid: state.pathParameters['uid'],
    ),
    routes: [
      _matchRoutes(
        (gid, state) =>
            '${profilePath(gid, state.pathParameters['uid'])}/matches',
        path: ':mid',
      ),
    ],
  ),
  GoRoute(
    path: 'head-to-head',
    builder: (context, state) => HeadToHeadScreen(
      groupId: state.pathParameters['gid']!,
      uid: state.pathParameters['uid'],
    ),
  ),
];

/// A match's result and its score edit, under the screen it was opened from
/// (Session or Recent matches), so Done and Back return there.
GoRoute _matchRoutes(
  String Function(String gid, GoRouterState state) from, {
  String path = 'matches/:mid',
}) => GoRoute(
  path: path,
  builder: (context, state) => MatchResultScreen(
    groupId: state.pathParameters['gid']!,
    matchId: state.pathParameters['mid']!,
    from: from(state.pathParameters['gid']!, state),
  ),
  routes: [
    GoRoute(
      path: 'edit',
      builder: (context, state) => RecordMatchScreen(
        groupId: state.pathParameters['gid']!,
        matchId: state.pathParameters['mid']!,
        from: from(state.pathParameters['gid']!, state),
      ),
    ),
  ],
);
