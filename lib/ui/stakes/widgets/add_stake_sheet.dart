import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dialogs.dart';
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
      Navigator.pop(context);
    }
  }

  void _setAgreed(bool value) => setState(() => _agreed = value);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final saving = ref.watch(stakeViewModelProvider(widget.groupId)).isLoading;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          bottom: 20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SheetHeader(
              title: 'Add a stake',
              action: TextButton(
                onPressed: _agreed && !saving ? _add : null,
                child: const Text(
                  'Add',
                  semanticsLabel: 'Add stake',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _item,
                    autofocus: true,
                    maxLength: maxStakeItem,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: "What's at stake",
                      helperText: "Like a protein bar, \$5 or buying Tim's.",
                      helperMaxLines: 2,
                      errorText: _error,
                    ),
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: MergeSemantics(
                      child: ListTile(
                        title: const Text('Everyone in this match agreed'),
                        subtitle: Text(widget.players, style: text.bodySmall),
                        trailing: CupertinoSwitch(
                          value: _agreed,
                          activeTrackColor: context.colors.green,
                          onChanged: _setAgreed,
                        ),
                        onTap: () => _setAgreed(!_agreed),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Each player on the losing team owes one to the winners. '
                      'No money moves through the app.',
                      style: text.labelSmall?.copyWith(
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
