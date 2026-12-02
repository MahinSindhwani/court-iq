import 'package:go_router/go_router.dart';

import '../ui/groups/widgets/create_join_screen.dart';
import '../ui/groups/widgets/group_settings_screen.dart';
import '../ui/groups/widgets/my_groups_screen.dart';
import '../ui/match/widgets/match_result_screen.dart';
import '../ui/profile/widgets/profile_screen.dart';
import '../ui/ranks/widgets/leaderboard_screen.dart';
import '../ui/record/widgets/record_match_screen.dart';
import '../ui/session/widgets/session_screen.dart';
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
              routes: [
                _matchRoutes(
                  (gid, state) =>
                      '/groups/$gid/leaderboard/players/${state.pathParameters['uid']}',
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: ':gid/profile',
          builder: (context, state) =>
              ProfileScreen(groupId: state.pathParameters['gid']!),
          routes: [_matchRoutes((gid, _) => '/groups/$gid/profile')],
        ),
      ],
    ),
  ],
);

/// A match's result and its score edit, under the screen it was opened from
/// (Session or a profile), so Done and Back return there.
GoRoute _matchRoutes(String Function(String gid, GoRouterState state) from) =>
    GoRoute(
      path: 'matches/:mid',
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
