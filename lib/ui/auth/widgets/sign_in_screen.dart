import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/page.dart';
import '../../core/error_message.dart';
import '../../core/loading.dart';
import '../view_models/auth_view_model.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _creating = false;
  bool _showPassword = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (ref.read(authViewModelProvider).isLoading) return;
    if (!_formKey.currentState!.validate()) return;
    final auth = ref.read(authViewModelProvider.notifier);
    if (_creating) {
      auth.signUp(_name.text, _email.text, _password.text);
    } else {
      auth.signIn(_email.text, _password.text);
    }
  }

  /// Starts the other mode with empty fields, no field errors and no old
  /// sign-in error.
  void _switchMode() {
    _name.clear();
    _email.clear();
    _password.clear();
    _formKey.currentState!.reset();
    ref.read(authViewModelProvider.notifier).clearError();
    setState(() => _creating = !_creating);
  }

  @override
  Widget build(BuildContext context) {
    final authAsync = ref.watch(authViewModelProvider);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: AutofillGroup(
            child: ListView(
              padding: pagePadding(context, top: 24, side: 24, width: 448),
              children: [
                const SizedBox(height: 32),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Image.asset(
                    'assets/images/logo.png',
                    width: 64,
                    height: 64,
                    excludeFromSemantics: true,
                  ),
                ),
                const SizedBox(height: 20),
                Text('Court IQ', style: text.headlineSmall),
                const SizedBox(height: 4),
                Text(
                  _creating
                      ? 'Create your account.'
                      : 'Sign in to see your groups.',
                  style: text.bodySmall,
                ),
                const SizedBox(height: 32),
                if (_creating) ...[
                  TextFormField(
                    controller: _name,
                    decoration: const InputDecoration(hintText: 'Name'),
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.name],
                    validator: validateName,
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _email,
                  decoration: const InputDecoration(hintText: 'Email'),
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  validator: validateEmail,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _password,
                  decoration: InputDecoration(
                    hintText: 'Password',
                    suffixIcon: IconButton(
                      icon: Icon(
                        _showPassword
                            ? CupertinoIcons.eye_slash
                            : CupertinoIcons.eye,
                      ),
                      tooltip: _showPassword
                          ? 'Hide password'
                          : 'Show password',
                      onPressed: () =>
                          setState(() => _showPassword = !_showPassword),
                    ),
                  ),
                  obscureText: !_showPassword,
                  textInputAction: TextInputAction.done,
                  autofillHints: [
                    _creating
                        ? AutofillHints.newPassword
                        : AutofillHints.password,
                  ],
                  onFieldSubmitted: (_) => _submit(),
                  validator: validatePassword,
                ),
                const SizedBox(height: 16),
                if (authAsync.hasError) ...[
                  ErrorMessage(error: authAsync.error!),
                  const SizedBox(height: 12),
                ],
                if (authAsync.isLoading)
                  const Loading()
                else
                  FilledButton(
                    onPressed: _submit,
                    child: Text(_creating ? 'Create account' : 'Sign in'),
                  ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: authAsync.isLoading ? null : _switchMode,
                  child: Text(
                    _creating
                        ? 'Have an account? Sign in'
                        : 'New here? Create an account',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
