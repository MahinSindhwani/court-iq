import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../ui/auth/widgets/auth_gate.dart';
import '../ui/core/not_found_screen.dart';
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
  errorBuilder: (context, state) => const NotFoundScreen(),
  routes: [
    _page(
      path: '/groups',
      builder: (context, state) => const MyGroupsScreen(),
      routes: [
        _page(
          path: 'new',
          builder: (context, state) => CreateJoinScreen(
            join: state.uri.queryParameters['mode'] == 'join',
          ),
        ),
        _page(
          path: ':gid/session',
          tab: true,
          builder: (context, state) =>
              SessionScreen(groupId: state.pathParameters['gid']!),
          routes: [
            _page(
              path: 'settings',
              builder: (context, state) =>
                  GroupSettingsScreen(groupId: state.pathParameters['gid']!),
            ),
            _page(
              path: 'teams',
              builder: (context, state) =>
                  TeamMakerScreen(groupId: state.pathParameters['gid']!),
              routes: [
                _page(
                  path: 'record',
                  builder: (context, state) =>
                      RecordMatchScreen(groupId: state.pathParameters['gid']!),
                ),
              ],
            ),
            _matchRoutes((gid, _) => '/groups/$gid/session'),
          ],
        ),
        _page(
          path: ':gid/leaderboard',
          tab: true,
          builder: (context, state) =>
              LeaderboardScreen(groupId: state.pathParameters['gid']!),
          routes: [
            // Another player's profile, under the leaderboard so its tab
            // stays selected and Back returns to it.
            _page(
              path: 'players/:uid',
              builder: (context, state) => ProfileScreen(
                groupId: state.pathParameters['gid']!,
                uid: state.pathParameters['uid']!,
              ),
              routes: _profileRoutes(),
            ),
          ],
        ),
        _page(
          path: ':gid/profile',
          tab: true,
          builder: (context, state) =>
              ProfileScreen(groupId: state.pathParameters['gid']!),
          routes: [
            ..._profileRoutes(),
            _page(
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

/// A route whose page asks for a sign-in first. The bottom bar's tabs fade
/// into each other instead of sliding like a new page.
GoRoute _page({
  required String path,
  required GoRouterWidgetBuilder builder,
  List<RouteBase> routes = const [],
  bool tab = false,
}) => GoRoute(
  path: path,
  builder: tab
      ? null
      : (context, state) => AuthGate(child: builder(context, state)),
  pageBuilder: tab
      ? (context, state) => CustomTransitionPage(
          key: state.pageKey,
          transitionDuration: const Duration(milliseconds: 150),
          reverseTransitionDuration: const Duration(milliseconds: 150),
          transitionsBuilder: (context, animation, _, child) =>
              FadeTransition(opacity: animation, child: child),
          child: AuthGate(child: builder(context, state)),
        )
      : null,
  routes: routes,
);

/// Recent matches and Head-to-head, under a profile: yours without a `uid`,
/// anyone else's with one. A match opened from the list returns to it.
List<GoRoute> _profileRoutes() => [
  _page(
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
  _page(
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
}) => _page(
  path: path,
  builder: (context, state) => MatchResultScreen(
    groupId: state.pathParameters['gid']!,
    matchId: state.pathParameters['mid']!,
    from: from(state.pathParameters['gid']!, state),
  ),
  routes: [
    _page(
      path: 'edit',
      builder: (context, state) => RecordMatchScreen(
        groupId: state.pathParameters['gid']!,
        matchId: state.pathParameters['mid']!,
        from: from(state.pathParameters['gid']!, state),
      ),
    ),
  ],
);
