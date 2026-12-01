import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../routing/router.dart';
import '../../core/error_message.dart';
import '../../core/loading.dart';
import '../../core/theme.dart';
import '../view_models/auth_state_view_model.dart';
import 'sign_in_screen.dart';

/// Signed out: the sign-in screen with no URL. Signed in: the router.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The router outlives a sign-out, so a new sign-in starts at My groups
    // instead of the last user's page. A reload while signed in skips this
    // because the previous state is still loading, so the URL is kept.
    ref.listen(authStateProvider, (previous, next) {
      final signedIn =
          previous?.hasValue == true &&
          previous!.value == null &&
          next.value != null;
      if (signedIn) router.go('/groups');
    });
    final userAsync = ref.watch(authStateProvider);
    return userAsync.when(
      loading: () => const _App(home: Scaffold(body: Loading())),
      error: (error, stackTrace) => _App(
        home: Scaffold(
          body: Center(child: ErrorMessage(error: error)),
        ),
      ),
      data: (user) {
        if (user == null) return const _App(home: SignInScreen());
        return MaterialApp.router(
          title: 'Court IQ',
          theme: appTheme,
          routerConfig: router,
        );
      },
    );
  }
}

/// A plain MaterialApp with one page and no routes.
class _App extends StatelessWidget {
  const _App({required this.home});

  final Widget home;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(title: 'Court IQ', theme: appTheme, home: home);
  }
}
