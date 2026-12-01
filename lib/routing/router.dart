import 'package:go_router/go_router.dart';

import '../ui/groups/widgets/groups_screen.dart';

final router = GoRouter(
  initialLocation: '/groups',
  routes: [
    GoRoute(path: '/groups', builder: (context, state) => const GroupsScreen()),
  ],
);
