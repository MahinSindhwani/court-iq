import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

enum GroupTab { session, ranks, profile }

/// The bottom bar shared by Session, Ranks and Profile in one group.
class GroupNavBar extends StatelessWidget {
  const GroupNavBar({
    super.key,
    required this.groupId,
    required this.uid,
    required this.current,
  });

  final String groupId;
  final String uid;
  final GroupTab current;

  void _open(BuildContext context, GroupTab tab) {
    if (tab == current) return;
    context.go(switch (tab) {
      GroupTab.session => '/groups/$groupId/session',
      GroupTab.ranks => '/groups/$groupId/ranks',
      GroupTab.profile => '/groups/$groupId/players/$uid',
    });
  }

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: current.index,
      onDestinationSelected: (index) => _open(context, GroupTab.values[index]),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.sports_tennis_outlined),
          selectedIcon: Icon(Icons.sports_tennis),
          label: 'Session',
        ),
        NavigationDestination(
          icon: Icon(Icons.leaderboard_outlined),
          selectedIcon: Icon(Icons.leaderboard),
          label: 'Ranks',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: 'Profile',
        ),
      ],
    );
  }
}
