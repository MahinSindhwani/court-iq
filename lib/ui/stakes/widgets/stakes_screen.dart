import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/error_message.dart';
import '../../core/group_nav_bar.dart';
import '../../core/group_title.dart';
import '../../core/loading.dart';
import '../../core/theme.dart';
import '../../groups/view_models/group_view_model.dart';
import '../view_models/stakes_view_model.dart';

/// Your stakes in one group: what you owe, what is owed to you and what is
/// settled.
class StakesScreen extends ConsumerWidget {
  const StakesScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(stakeViewModelProvider(groupId), (previous, next) {
      if (next.hasError && !next.isLoading) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(next.error.toString())));
      }
    });
    final groupName = ref.watch(groupProvider(groupId)).value?.name ?? '';
    final viewAsync = ref.watch(stakesViewProvider(groupId));
    final busy = ref.watch(stakeViewModelProvider(groupId)).isLoading;
    return Scaffold(
      appBar: AppBar(
        title: GroupTitle(title: 'Stakes', groupName: groupName),
      ),
      body: viewAsync.when(
        skipLoadingOnReload: true,
        loading: () => const Loading(),
        error: (error, stackTrace) => Center(child: ErrorMessage(error: error)),
        data: (view) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          children: [
            if (view.owe.isEmpty && view.owed.isEmpty && view.settled.isEmpty)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'No stakes yet. Add one on the Team maker.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            if (view.owe.isNotEmpty)
              _Section(title: 'You owe', lines: view.owe),
            if (view.owed.isNotEmpty)
              _Section(
                title: 'Owed to you',
                lines: view.owed,
                action: (line) => FilledButton(
                  onPressed: busy
                      ? null
                      : () => ref
                            .read(stakeViewModelProvider(groupId).notifier)
                            .markPaid(line.id),
                  child: const Text('Mark paid'),
                ),
              ),
            if (view.settled.isNotEmpty)
              _Section(title: 'Settled', lines: view.settled, muted: true),
            const SizedBox(height: 16),
            Text(
              'The app keeps a record only. No money moves through it.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      bottomNavigationBar: GroupNavBar(
        groupId: groupId,
        current: GroupTab.profile,
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.lines,
    this.action,
    this.muted = false,
  });

  final String title;
  final List<StakeLine> lines;
  final Widget Function(StakeLine line)? action;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(title.toUpperCase(), style: text.labelSmall),
        ),
        const SizedBox(height: 8),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (index, line) in lines.indexed) ...[
                if (index > 0)
                  const Divider(
                    height: 1,
                    indent: 16,
                    color: AppColors.divider,
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              line.title,
                              style: text.titleMedium?.copyWith(
                                color: muted
                                    ? AppColors.textSecondary
                                    : AppColors.text,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(line.detail, style: text.bodySmall),
                          ],
                        ),
                      ),
                      if (action != null) ...[
                        const SizedBox(width: 8),
                        action!(line),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
