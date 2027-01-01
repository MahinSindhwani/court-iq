import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'routing/router.dart';
import 'ui/auth/view_models/auth_state_view_model.dart';
import 'ui/core/theme.dart';

/// One router for the whole app, signed in or not, so a reload or a link
/// keeps its page through sign-in.
class CourtIqApp extends ConsumerWidget {
  const CourtIqApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The next sign-in starts at My groups, not at the last user's page.
    ref.listen(authStateProvider, (previous, next) {
      final signedOut =
          previous?.value != null && next.hasValue && next.value == null;
      if (signedOut) router.go('/groups');
    });
    return MaterialApp.router(
      title: 'Court IQ',
      theme: lightTheme,
      darkTheme: darkTheme,
      // The browser's own bars match the page.
      color: MediaQuery.platformBrightnessOf(context) == Brightness.dark
          ? AppColors.dark.background
          : AppColors.light.background,
      routerConfig: router,
    );
  }
}
