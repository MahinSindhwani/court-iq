import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'page.dart';
import 'theme.dart';

enum GroupTab { session, leaderboard, profile }

/// The bottom bar shared by Session, Leaderboard and Profile in one group.
class GroupNavBar extends StatelessWidget {
  const GroupNavBar({super.key, required this.groupId, required this.current});

  final String groupId;
  final GroupTab current;

  void _open(BuildContext context, GroupTab tab) {
    if (tab == current) return;
    context.go(switch (tab) {
      GroupTab.session => '/groups/$groupId/session',
      GroupTab.leaderboard => '/groups/$groupId/leaderboard',
      GroupTab.profile => '/groups/$groupId/profile',
    });
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.card,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: pageWidth),
          child: NavigationBar(
            selectedIndex: current.index,
            onDestinationSelected: (index) =>
                _open(context, GroupTab.values[index]),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.sports_tennis_outlined),
                selectedIcon: Icon(Icons.sports_tennis),
                label: 'Session',
              ),
              NavigationDestination(
                icon: Icon(Icons.leaderboard_outlined),
                selectedIcon: Icon(Icons.leaderboard),
                label: 'Leaderboard',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
