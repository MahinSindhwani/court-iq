import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../auth/view_models/auth_view_model.dart';
import '../view_models/profile_view_model.dart';

/// Changes your name in every group.
class EditNameDialog extends ConsumerStatefulWidget {
  const EditNameDialog({super.key, required this.name});

  final String name;

  @override
  ConsumerState<EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends ConsumerState<EditNameDialog> {
  late final _name = TextEditingController(text: widget.name);
  String? _problem;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final problem = validateName(_name.text);
    setState(() => _problem = problem);
    if (problem != null) return;
    await ref.read(editNameViewModelProvider.notifier).save(_name.text);
    if (!mounted) return;
    if (!ref.read(editNameViewModelProvider).hasError) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(editNameViewModelProvider);
    final error = _problem ?? (state.hasError ? '${state.error}' : null);
    const font = TextStyle(fontFamily: appFont);
    return CupertinoAlertDialog(
      title: const Text('Edit name', style: font),
      content: Column(
        children: [
          Text(
            error ?? 'Changes your name in every group.',
            style: error == null
                ? font
                : font.copyWith(color: context.colors.coralText),
          ),
          const SizedBox(height: 14),
          Semantics(
            label: 'Name',
            child: CupertinoTextField(
              controller: _name,
              autofocus: true,
              maxLength: 30,
              placeholder: 'Name',
              textCapitalization: TextCapitalization.words,
              padding: const EdgeInsets.all(10),
              style: Theme.of(context).textTheme.bodyLarge,
              onSubmitted: (_) => _save(),
            ),
          ),
        ],
      ),
      actions: [
        CupertinoDialogAction(
          textStyle: font,
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        CupertinoDialogAction(
          isDefaultAction: true,
          textStyle: font,
          onPressed: state.isLoading ? null : _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
