import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Shown for an address that isn't a page.
class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Page not found', style: text.titleLarge),
              const SizedBox(height: 8),
              Text(
                'The link may be wrong or out of date.',
                textAlign: TextAlign.center,
                style: text.bodySmall,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => context.go('/groups'),
                child: const Text('Go to My groups'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
