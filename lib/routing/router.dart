import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../ui/auth/widgets/auth_gate.dart';
import '../ui/core/group_tabs.dart';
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
import 'ios_page.dart';

final _root = GlobalKey<NavigatorState>();

final router = GoRouter(
  navigatorKey: _root,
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
        // The tabs. Pages that cover the tab bar open on the root navigator.
        StatefulShellRoute.indexedStack(
          pageBuilder: (context, state, shell) => IosPage(
            key: state.pageKey,
            child: AuthGate(
              child: GroupTabs(
                groupId: state.pathParameters['gid']!,
                location: state.uri.toString(),
                shell: shell,
              ),
            ),
          ),
          // Only the first page's address is used from these; the group is
          // always in the address being opened.
          branches: [
            StatefulShellBranch(
              initialLocation: '/groups/_/session',
              routes: [
                _page(
                  path: ':gid/session',
                  builder: (context, state) =>
                      SessionScreen(groupId: state.pathParameters['gid']!),
                  routes: [
                    _page(
                      path: 'settings',
                      covers: true,
                      builder: (context, state) => GroupSettingsScreen(
                        groupId: state.pathParameters['gid']!,
                      ),
                    ),
                    _page(
                      path: 'teams',
                      covers: true,
                      builder: (context, state) => TeamMakerScreen(
                        groupId: state.pathParameters['gid']!,
                      ),
                      routes: [
                        _page(
                          path: 'record',
                          covers: true,
                          builder: (context, state) => RecordMatchScreen(
                            groupId: state.pathParameters['gid']!,
                          ),
                        ),
                      ],
                    ),
                    _matchRoutes((gid, _) => '/groups/$gid/session'),
                  ],
                ),
              ],
            ),
            StatefulShellBranch(
              initialLocation: '/groups/_/leaderboard',
              routes: [
                _page(
                  path: ':gid/leaderboard',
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
              ],
            ),
            StatefulShellBranch(
              initialLocation: '/groups/_/profile',
              routes: [
                _page(
                  path: ':gid/profile',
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
        ),
      ],
    ),
  ],
);

/// A route whose page asks for a sign-in first. One that [covers] the tab
/// bar slides over it.
GoRoute _page({
  required String path,
  required GoRouterWidgetBuilder builder,
  List<RouteBase> routes = const [],
  bool covers = false,
}) => GoRoute(
  path: path,
  parentNavigatorKey: covers ? _root : null,
  pageBuilder: (context, state) => IosPage(
    key: state.pageKey,
    child: AuthGate(child: builder(context, state)),
  ),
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
  covers: true,
  builder: (context, state) => MatchResultScreen(
    groupId: state.pathParameters['gid']!,
    matchId: state.pathParameters['mid']!,
    from: from(state.pathParameters['gid']!, state),
  ),
  routes: [
    _page(
      path: 'edit',
      covers: true,
      builder: (context, state) => RecordMatchScreen(
        groupId: state.pathParameters['gid']!,
        matchId: state.pathParameters['mid']!,
        from: from(state.pathParameters['gid']!, state),
      ),
    ),
  ],
);
