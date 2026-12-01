import 'package:flutter/material.dart';

import '../../domain/models/rank.dart';
import 'delta_chip.dart';
import 'error_message.dart';
import 'group_nav_bar.dart';
import 'player_avatar.dart';
import 'rank_badge.dart';
import 'theme.dart';

/// Temporary screen to check the theme and shared widgets. Removed in #4.
class PreviewScreen extends StatefulWidget {
  const PreviewScreen({super.key, required this.tab});

  final GroupTab tab;

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  bool _doubles = true;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      bottomNavigationBar: GroupNavBar(
        groupId: 'demo',
        uid: 'me',
        current: widget.tab,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Thursday Smashers', style: text.headlineSmall),
            Text('Preview of the shared widgets', style: text.bodySmall),
            const SizedBox(height: 16),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: false, label: Text('Singles')),
                ButtonSegment(value: true, label: Text('Doubles')),
              ],
              selected: {_doubles},
              onSelectionChanged: (value) =>
                  setState(() => _doubles = value.first),
            ),
            const SizedBox(height: 16),
            const Card(
              child: Column(
                children: [
                  _PlayerRow('Mahin Sindhwani', Rank.netHunter, 1139, 9),
                  Divider(indent: 68),
                  _PlayerRow('Priya', Rank.smashArtist, 1206, -9),
                  Divider(indent: 68),
                  _PlayerRow('Arjun', Rank.dropShot, 1055, 0),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text('RANKS', style: text.labelSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [for (final rank in Rank.values) RankBadge(rank: rank)],
            ),
            const SizedBox(height: 16),
            const TextField(
              decoration: InputDecoration(labelText: 'Group name'),
            ),
            const SizedBox(height: 8),
            const ErrorMessage(error: 'Code not found. Check with your admin.'),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {},
                    child: const Text('Take a break'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () {},
                    child: const Text('Make teams'),
                  ),
                ),
              ],
            ),
            TextButton(
              onPressed: () {},
              style: TextButton.styleFrom(foregroundColor: AppColors.coralText),
              child: const Text('End session'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayerRow extends StatelessWidget {
  const _PlayerRow(this.name, this.rank, this.rating, this.change);

  final String name;
  final Rank rank;
  final int rating;
  final int change;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: PlayerAvatar(name: name),
      title: Text(name, style: Theme.of(context).textTheme.titleMedium),
      subtitle: Align(
        alignment: Alignment.centerLeft,
        child: RankBadge(rank: rank),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$rating',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontFeatures: tabularFigures,
            ),
          ),
          const SizedBox(width: 8),
          DeltaChip(change: change),
        ],
      ),
    );
  }
}
