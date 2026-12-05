import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../view_models/stakes_view_model.dart';

/// Adds a stake on these teams. One phone adds it for everyone, so the
/// player adding it confirms that everyone in the match agreed.
class AddStakeSheet extends ConsumerStatefulWidget {
  const AddStakeSheet({
    super.key,
    required this.groupId,
    required this.teamA,
    required this.teamB,
    required this.players,
  });

  final String groupId;
  final List<String> teamA;
  final List<String> teamB;

  /// "Priya S., Dev K., Mahin S. and Arjun S."
  final String players;

  @override
  ConsumerState<AddStakeSheet> createState() => _AddStakeSheetState();
}

class _AddStakeSheetState extends ConsumerState<AddStakeSheet> {
  final _item = TextEditingController();
  var _agreed = false;
  String? _error;

  @override
  void dispose() {
    _item.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final error = stakeItemError(_item.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    final viewModel = ref.read(stakeViewModelProvider(widget.groupId).notifier);
    await viewModel.add(_item.text, widget.teamA, widget.teamB);
    if (!mounted) return;
    final state = ref.read(stakeViewModelProvider(widget.groupId));
    if (state.hasError) {
      setState(() => _error = state.error.toString());
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final saving = ref.watch(stakeViewModelProvider(widget.groupId)).isLoading;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Add a stake', style: text.titleLarge),
          const SizedBox(height: 6),
          Text(
            'Each player on the losing team owes one to the winners. '
            'No money moves through the app.',
            style: text.bodySmall,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _item,
            autofocus: true,
            maxLength: maxStakeItem,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: "What's at stake",
              helperText: "Like a protein bar, \$5 or buying Tim's.",
              errorText: _error,
            ),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
          const SizedBox(height: 8),
          Material(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(12),
            clipBehavior: Clip.antiAlias,
            child: CheckboxListTile(
              value: _agreed,
              onChanged: (value) => setState(() => _agreed = value ?? false),
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('Everyone in this match agreed'),
              subtitle: Text(widget.players),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _agreed && !saving ? _add : null,
                child: const Text('Add stake'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
