import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'page.dart';

/// Shown for an address that isn't a page.
class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: EmptyState(
        icon: CupertinoIcons.link,
        title: 'Page not found',
        message: 'The link may be wrong or out of date.',
        action: FilledButton(
          onPressed: () => context.go('/groups'),
          child: const Text('Go to My groups'),
        ),
      ),
    );
  }
}
