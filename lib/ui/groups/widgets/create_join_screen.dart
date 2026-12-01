import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/error_message.dart';
import '../../core/loading.dart';
import '../view_models/create_join_view_model.dart';

class CreateJoinScreen extends ConsumerStatefulWidget {
  const CreateJoinScreen({super.key, this.join = false});

  final bool join;

  @override
  ConsumerState<CreateJoinScreen> createState() => _CreateJoinScreenState();
}

class _CreateJoinScreenState extends ConsumerState<CreateJoinScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _code = TextEditingController();
  late bool _joining = widget.join;

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  /// Starts the other mode with empty fields and no old errors.
  void _switchMode(bool joining) {
    _name.clear();
    _code.clear();
    _formKey.currentState!.reset();
    ref.read(createJoinViewModelProvider.notifier).clearError();
    setState(() => _joining = joining);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final viewModel = ref.read(createJoinViewModelProvider.notifier);
    if (!_joining) {
      await viewModel.create(_name.text);
      return;
    }
    final groupId = await viewModel.join(_code.text);
    if (groupId != null && mounted) context.go('/groups/$groupId/session');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(createJoinViewModelProvider);
    final created = state.value;
    return Scaffold(
      appBar: AppBar(title: Text(_joining ? 'Join a group' : 'New group')),
      body: created != null
          ? _Created(group: created)
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: false, label: Text('Create')),
                      ButtonSegment(value: true, label: Text('Join')),
                    ],
                    selected: {_joining},
                    onSelectionChanged: state.isLoading
                        ? null
                        : (value) => _switchMode(value.first),
                  ),
                  const SizedBox(height: 24),
                  if (_joining)
                    TextFormField(
                      controller: _code,
                      decoration: const InputDecoration(
                        labelText: 'Invite code',
                      ),
                      textCapitalization: TextCapitalization.characters,
                      maxLength: 6,
                      validator: validateCode,
                    )
                  else
                    TextFormField(
                      controller: _name,
                      decoration: const InputDecoration(
                        labelText: 'Group name',
                      ),
                      textCapitalization: TextCapitalization.words,
                      validator: validateGroupName,
                    ),
                  const SizedBox(height: 16),
                  if (state.hasError) ...[
                    ErrorMessage(error: state.error!),
                    const SizedBox(height: 12),
                  ],
                  if (state.isLoading)
                    const Loading()
                  else
                    FilledButton(
                      onPressed: _submit,
                      child: Text(_joining ? 'Join' : 'Create group'),
                    ),
                ],
              ),
            ),
    );
  }
}

/// Shown after creating a group: its invite code to share.
class _Created extends StatelessWidget {
  const _Created({required this.group});

  final NewGroup group;

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: group.code));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Code copied.')));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Group created', style: text.titleLarge),
        const SizedBox(height: 4),
        Text('Share this code so friends can join.', style: text.bodySmall),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    group.code,
                    style: text.headlineSmall?.copyWith(letterSpacing: 4),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.copy),
                  tooltip: 'Copy code',
                  onPressed: () => _copy(context),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () => context.go('/groups/${group.id}/session'),
          child: const Text('Open group'),
        ),
      ],
    );
  }
}
