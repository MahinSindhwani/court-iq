import 'package:flutter/material.dart';

import '../../auth/widgets/sign_out_button.dart';

/// Placeholder for My groups. Replaced in #5.
class GroupsScreen extends StatelessWidget {
  const GroupsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My groups'),
        actions: const [SignOutButton()],
      ),
      body: Center(
        child: Text(
          'Your groups will show here.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    );
  }
}
