import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/error_message.dart';
import '../../core/loading.dart';
import '../view_models/auth_state_view_model.dart';
import 'sign_in_screen.dart';

/// Wraps every page: the page itself when signed in, otherwise the sign-in
/// screen in its place, at the same address.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(authStateProvider)
        .when(
          loading: () => const Scaffold(body: Loading()),
          error: (error, stackTrace) => Scaffold(
            body: Center(child: ErrorMessage(error: error)),
          ),
          data: (user) {
            if (user != null) return child;
            // The pages underneath are gated too; only the top one asks.
            return ModalRoute.isCurrentOf(context) ?? true
                ? const SignInScreen()
                : const Scaffold();
          },
        );
  }
}
