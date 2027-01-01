import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/match.dart';
import '../../../domain/models/match_result.dart';
import '../../../domain/models/match_type.dart';
import '../../groups/view_models/group_view_model.dart';
import '../../profile/view_models/profile_view_model.dart';
import '../../ranks/view_models/ratings_view_model.dart';
import '../../record/view_models/record_match_view_model.dart';
import '../../session/view_models/session_view_model.dart';

enum Outcome { win, draw, loss }

class PlayerRecord {
  const PlayerRecord({this.wins = 0, this.draws = 0, this.losses = 0});

  final int wins;
  final int draws;
  final int losses;

  int get played => wins + draws + losses;

  PlayerRecord add(Outcome outcome) => PlayerRecord(
    wins: wins + (outcome == Outcome.win ? 1 : 0),
    draws: draws + (outcome == Outcome.draw ? 1 : 0),
    losses: losses + (outcome == Outcome.loss ? 1 : 0),
  );
}

/// A player's record against each opponent and with each partner.
class HeadToHead {
  const HeadToHead({required this.opponents, required this.partners});

  final Map<String, PlayerRecord> opponents;
  final Map<String, PlayerRecord> partners;
}

/// Every [type] match [uid] played, from their side. A doubles match counts
/// once for each of the two opponents and once for the partner.
HeadToHead headToHead(List<Match> matches, String uid, MatchType type) {
  final opponents = <String, PlayerRecord>{};
  final partners = <String, PlayerRecord>{};
  for (final match in matches) {
    if (match.type != type || !match.players.contains(uid)) continue;
    final onA = match.teamA.contains(uid);
    final outcome = switch (matchResult(match.sets)) {
      MatchResult.draw => Outcome.draw,
      MatchResult.teamA => onA ? Outcome.win : Outcome.loss,
      MatchResult.teamB => onA ? Outcome.loss : Outcome.win,
    };
    for (final other in onA ? match.teamB : match.teamA) {
      opponents[other] = (opponents[other] ?? const PlayerRecord()).add(
        outcome,
      );
    }
    for (final other in onA ? match.teamA : match.teamB) {
      if (other == uid) continue;
      partners[other] = (partners[other] ?? const PlayerRecord()).add(outcome);
    }
  }
  return HeadToHead(opponents: opponents, partners: partners);
}

/// One opponent or partner, ready to show.
class HeadToHeadRow {
  const HeadToHeadRow({
    required this.name,
    required this.fullName,
    required this.wins,
    required this.draws,
    required this.losses,
    required this.played,
    required this.record,
  });

  final String name;

  /// For the avatar, whose colour comes from the whole name.
  final String fullName;

  /// "4W", "1D", "2L"
  final String wins;
  final String draws;
  final String losses;

  /// "7 matches"
  final String played;

  /// For the win, draw and loss bar.
  final PlayerRecord record;
}

class HeadToHeadView {
  const HeadToHeadView({
    required this.name,
    required this.against,
    required this.partners,
    required this.empty,
  });

  /// The player whose record this is, "Mahin Sindhwani"
  final String name;
  final List<HeadToHeadRow> against;

  /// Empty in singles.
  final List<HeadToHeadRow> partners;

  /// "No doubles matches yet."
  final String empty;
}

HeadToHeadView headToHeadView({
  required String uid,
  required MatchType mode,
  required Map<String, String> names,
  required List<Match> matches,
}) {
  final h2h = headToHead(matches, uid, mode);

  // A player who left keeps the name saved on their last match.
  final saved = {for (final match in matches) ...match.names};
  String name(String id) => names[id] ?? saved[id] ?? 'Unknown';

  List<HeadToHeadRow> rows(Map<String, PlayerRecord> records) =>
      [
        for (final MapEntry(key: id, value: record) in records.entries)
          HeadToHeadRow(
            name: shortName(name(id)),
            fullName: name(id),
            wins: '${record.wins}W',
            draws: '${record.draws}D',
            losses: '${record.losses}L',
            played: record.played == 1 ? '1 match' : '${record.played} matches',
            record: record,
          ),
      ]..sort(
        (a, b) => a.record.played != b.record.played
            ? b.record.played.compareTo(a.record.played)
            : a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );

  return HeadToHeadView(
    name: name(uid),
    against: rows(h2h.opponents),
    partners: rows(h2h.partners),
    empty:
        'No ${mode == MatchType.singles ? 'singles' : 'doubles'} matches yet.',
  );
}

final headToHeadProvider = FutureProvider.autoDispose
    .family<HeadToHeadView, ProfileKey>((ref, key) async {
      final members = await ref.watch(membersProvider(key.groupId).future);
      final matches = await ref.watch(matchesProvider(key.groupId).future);
      requirePlayer(key.uid, members, matches);
      return headToHeadView(
        uid: key.uid,
        mode: ref.watch(ratingModeProvider),
        names: {for (final member in members) member.uid: member.name},
        matches: matches,
      );
    });
