import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    await ref.read(editNameViewModelProvider.notifier).save(_name.text);
    if (!mounted) return;
    if (!ref.read(editNameViewModelProvider).hasError) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(editNameViewModelProvider);
    return AlertDialog(
      title: const Text('Edit name'),
      content: Form(
        key: _form,
        child: TextFormField(
          controller: _name,
          autofocus: true,
          maxLength: 30,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: 'Name',
            helperText: 'Changes your name in every group.',
            helperMaxLines: 2,
            errorText: state.hasError ? state.error.toString() : null,
            errorMaxLines: 2,
          ),
          validator: validateName,
          onFieldSubmitted: (_) => _save(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: state.isLoading ? null : _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
