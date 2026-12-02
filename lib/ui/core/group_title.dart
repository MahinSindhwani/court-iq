import 'package:flutter/material.dart';

/// A group tab's header: the tab's name with the group's name underneath, so
/// it is clear which group you are in.
class GroupTitle extends StatelessWidget {
  const GroupTitle({super.key, required this.title, required this.groupName});

  final String title;
  final String groupName;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        if (groupName.isNotEmpty)
          Text(
            groupName,
            style: Theme.of(context).textTheme.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
      ],
    );
  }
}
