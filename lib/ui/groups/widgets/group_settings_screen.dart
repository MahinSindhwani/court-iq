import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/error_message.dart';
import '../../core/loading.dart';
import '../../core/player_avatar.dart';
import '../../core/theme.dart';
import '../view_models/group_settings_view_model.dart';
import '../view_models/group_view_model.dart';
import 'admin_tag.dart';
import 'invite_code_card.dart';

class GroupSettingsScreen extends ConsumerWidget {
  const GroupSettingsScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(groupSettingsProvider(groupId));
    // The session page below keeps the group loaded, so the name is ready.
    final name = ref.watch(groupProvider(groupId)).value?.name ?? '';
    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: settingsAsync.when(
        loading: () => const Loading(),
        error: (error, stackTrace) => Center(child: ErrorMessage(error: error)),
        data: (settings) => _Body(groupId: groupId, settings: settings),
      ),
    );
  }
}

/// Asks before an action. Returns true when the user confirms.
Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(foregroundColor: AppColors.coralText),
          child: Text(action),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

class _Body extends ConsumerWidget {
  const _Body({required this.groupId, required this.settings});

  final String groupId;
  final GroupSettings settings;

  Future<void> _leave(BuildContext context, WidgetRef ref) async {
    final confirmed = await _confirm(
      context,
      title: 'Leave ${settings.name}?',
      message: settings.leaveQuestion,
      action: 'Leave',
    );
    if (!confirmed) return;
    final left = await ref
        .read(groupSettingsViewModelProvider(groupId).notifier)
        .leave();
    if (left && context.mounted) context.go('/groups');
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirmed = await _confirm(
      context,
      title: 'Delete ${settings.name}?',
      message: "This deletes the group for everyone. It can't be undone.",
      action: 'Delete',
    );
    if (!confirmed) return;
    final deleted = await ref
        .read(groupSettingsViewModelProvider(groupId).notifier)
        .deleteGroup();
    if (deleted && context.mounted) context.go('/groups');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final command = ref.watch(groupSettingsViewModelProvider(groupId));
    final text = Theme.of(context).textTheme;
    final busy = command.isLoading;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('INVITE CODE', style: text.labelSmall),
        const SizedBox(height: 8),
        InviteCodeCard(code: settings.code),
        const SizedBox(height: 24),
        Text('PLAYERS · ${settings.players.length}', style: text.labelSmall),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              for (final (index, player) in settings.players.indexed) ...[
                if (index > 0) const Divider(indent: 68),
                _PlayerRow(
                  groupId: groupId,
                  player: player,
                  canManage: settings.isAdmin && !player.isMe && !busy,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
        if (command.hasError) ...[
          ErrorMessage(error: command.error!),
          const SizedBox(height: 12),
        ],
        OutlinedButton(
          onPressed: busy ? null : () => _leave(context, ref),
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.coralText),
          child: const Text('Leave group'),
        ),
        if (settings.leaveNote case final note?) ...[
          const SizedBox(height: 6),
          Text(note, textAlign: TextAlign.center, style: text.bodySmall),
        ],
        if (settings.isAdmin) ...[
          const SizedBox(height: 16),
          TextButton(
            onPressed: busy ? null : () => _delete(context, ref),
            style: TextButton.styleFrom(foregroundColor: AppColors.coralText),
            child: const Text('Delete group'),
          ),
        ],
      ],
    );
  }
}

enum _PlayerAction { makeAdmin, remove }

class _PlayerRow extends ConsumerWidget {
  const _PlayerRow({
    required this.groupId,
    required this.player,
    required this.canManage,
  });

  final String groupId;
  final SettingsPlayer player;
  final bool canManage;

  Future<void> _act(
    BuildContext context,
    WidgetRef ref,
    _PlayerAction action,
  ) async {
    final viewModel = ref.read(
      groupSettingsViewModelProvider(groupId).notifier,
    );
    final (title, message, label) = switch (action) {
      _PlayerAction.makeAdmin => (
        'Make ${player.name} admin?',
        "You'll stop being admin.",
        'Make admin',
      ),
      _PlayerAction.remove => (
        'Remove ${player.name}?',
        'They can join again with the invite code.',
        'Remove',
      ),
    };
    final confirmed = await _confirm(
      context,
      title: title,
      message: message,
      action: label,
    );
    if (!confirmed) return;
    switch (action) {
      case _PlayerAction.makeAdmin:
        await viewModel.makeAdmin(player.uid);
      case _PlayerAction.remove:
        await viewModel.remove(player.uid);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      leading: PlayerAvatar(name: player.name),
      title: Text(
        player.isMe ? '${player.name} (you)' : player.name,
        style: Theme.of(context).textTheme.titleMedium,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (player.isAdmin) const AdminTag(),
          if (canManage)
            PopupMenuButton<_PlayerAction>(
              tooltip: 'Manage ${player.name}',
              onSelected: (action) => _act(context, ref, action),
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: _PlayerAction.makeAdmin,
                  child: Text('Make admin'),
                ),
                PopupMenuItem(
                  value: _PlayerAction.remove,
                  child: Text('Remove'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
