import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'page.dart';
import 'theme.dart';

/// Session, Leaderboard and Profile in one group, over a tab bar that stays
/// still. Each tab keeps its page and scroll position.
class GroupTabs extends StatefulWidget {
  const GroupTabs({
    super.key,
    required this.groupId,
    required this.location,
    required this.shell,
  });

  final String groupId;

  /// The address being shown, remembered for when its tab is opened again.
  final String location;
  final StatefulNavigationShell shell;

  @override
  State<GroupTabs> createState() => _GroupTabsState();
}

class _GroupTabsState extends State<GroupTabs> {
  static const _tabs = ['session', 'leaderboard', 'profile'];

  final _last = <int, String>{};

  @override
  void initState() {
    super.initState();
    _last[widget.shell.currentIndex] = widget.location;
  }

  @override
  void didUpdateWidget(GroupTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.groupId != widget.groupId) _last.clear();
    _last[widget.shell.currentIndex] = widget.location;
  }

  /// Opens a tab where it was left. Tapping the open tab goes to its first
  /// page.
  void _open(int index) {
    final first = '/groups/${widget.groupId}/${_tabs[index]}';
    final open = index == widget.shell.currentIndex;
    context.go(open ? first : _last[index] ?? first);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: widget.shell,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: context.colors.background,
          border: Border(
            top: BorderSide(color: context.colors.line, width: 0.5),
          ),
        ),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: pageWidth),
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.2,
              child: CupertinoTabBar(
                currentIndex: widget.shell.currentIndex,
                onTap: _open,
                height: 54,
                iconSize: 26,
                border: null,
                backgroundColor: context.colors.background,
                activeColor: context.colors.green,
                inactiveColor: context.colors.textSecondary,
                items: const [
                  BottomNavigationBarItem(
                    icon: Icon(Icons.sports_tennis),
                    label: 'Session',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(CupertinoIcons.chart_bar),
                    activeIcon: Icon(CupertinoIcons.chart_bar_fill),
                    label: 'Leaderboard',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(CupertinoIcons.person),
                    activeIcon: Icon(CupertinoIcons.person_fill),
                    label: 'Profile',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
