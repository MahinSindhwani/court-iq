import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/firebase_auth_repository.dart';
import '../../../data/repositories/firebase_group_repository.dart';
import '../../../data/repositories/group_repository.dart';
import '../../../domain/models/match.dart';
import '../../../domain/models/match_type.dart';
import '../../../domain/models/member.dart';
import '../../../domain/models/player_rating.dart';
import '../../../domain/models/rank.dart';
import '../../auth/view_models/auth_state_view_model.dart';
import '../../groups/view_models/group_view_model.dart';
import '../../ranks/view_models/leaderboard_view_model.dart';
import '../../ranks/view_models/ratings_view_model.dart';
import '../../session/view_models/session_view_model.dart';

/// One point on the rating chart. Point 0 is the starting rating.
class ChartPoint {
  const ChartPoint({
    required this.match,
    required this.rating,
    required this.label,
  });

  final int match;
  final double rating;

  /// "vs Arjun S. · +12", shown when the point is touched.
  final String label;
}

/// A dashed line on the chart where a rank starts.
class RankLine {
  const RankLine({required this.rating, required this.label});

  final double rating;

  /// "Net Hunter · 1100"
  final String label;
}

/// One day's matches on Recent matches.
class MatchDay {
  const MatchDay({required this.label, required this.matches});

  /// "Thu, Nov 26"
  final String label;

  /// Newest first, the player's team on top.
  final List<MatchLine> matches;
}

/// Everything the Profile screen shows for one player in one mode.
class ProfileView {
  const ProfileView({
    required this.name,
    required this.isMe,
    required this.rank,
    required this.status,
    required this.streak,
    required this.ratingTitle,
    required this.rating,
    required this.change,
    required this.points,
    required this.rankLines,
    required this.minY,
    required this.maxY,
    required this.lastSessionFrom,
    required this.wins,
    required this.draws,
    required this.losses,
    required this.matchCount,
    required this.days,
    required this.empty,
  });

  final String name;
  final bool isMe;

  /// Null while Unranked.
  final Rank? rank;

  /// "Unranked · 3 games left", "Inactive" or null.
  final String? status;

  /// "3-win streak", or null.
  final String? streak;

  /// "Doubles rating"
  final String ratingTitle;

  /// "1139"
  final String rating;

  /// Rating change over the player's last session, or null before any match.
  final int? change;

  /// Empty before any match.
  final List<ChartPoint> points;
  final List<RankLine> rankLines;
  final double minY;
  final double maxY;

  /// Where the shaded last session starts on the chart.
  final double lastSessionFrom;
  final String wins;
  final String draws;
  final String losses;

  /// "23", every match in this mode.
  final String matchCount;

  /// Every match in this mode, newest day first.
  final List<MatchDay> days;

  /// "No doubles matches yet."
  final String empty;
}

/// A profile's path: yours under the Profile tab, anyone else's under the
/// leaderboard. Its matches and head-to-head open below it.
String profilePath(String groupId, String? uid) => uid == null
    ? '/groups/$groupId/profile'
    : '/groups/$groupId/leaderboard/players/$uid';

/// "+12", "−8" or "0".
String signed(int change) => switch (change) {
  > 0 => '+$change',
  < 0 => '−${-change}',
  _ => '0',
};

ProfileView profileView({
  required String uid,
  required String me,
  required MatchType mode,
  required List<Member> members,
  required List<Match> matches,
  required PlayerRating? rating,
}) {
  final names = {for (final member in members) member.uid: member.name};
  // A player who left keeps the name saved on their last match.
  final saved = {for (final match in matches) ...match.names};
  final byId = {for (final match in matches) match.id: match};
  final history = rating?.history ?? const <RatingPoint>[];
  final played = rating?.matches ?? 0;

  // "Arjun S. + Dev K.", the other team, for the chart's labels.
  String opponents(Match match) => teamName(
    match.teamA.contains(uid) ? match.teamB : match.teamA,
    shortNames(matchNames(match, names)),
  );

  final points = history.isEmpty
      ? const <ChartPoint>[]
      : [
          ChartPoint(
            match: 0,
            rating: startingRating,
            label: 'Start · ${startingRating.round()}',
          ),
          for (final (index, point) in history.indexed)
            ChartPoint(
              match: index + 1,
              rating: point.rating,
              label:
                  'vs ${opponents(byId[point.matchId]!)} · '
                  '${signed(point.change.round())}',
            ),
        ];

  // The last session is every match from the session of the latest one.
  var from = history.length;
  final lastSession = history.isEmpty
      ? null
      : byId[history.last.matchId]!.sessionId;
  while (from > 0 &&
      byId[history[from - 1].matchId]!.sessionId == lastSession) {
    from--;
  }
  final change = history.isEmpty
      ? null
      : (history.last.rating -
                (from == 0 ? startingRating : history[from - 1].rating))
            .round();

  final ratings = points.map((point) => point.rating);
  final minY = ratings.isEmpty
      ? 0.0
      : ratings.reduce((a, b) => a < b ? a : b) - 50;
  final maxY = ratings.isEmpty
      ? 0.0
      : ratings.reduce((a, b) => a > b ? a : b) + 50;
  final current = rating?.rating ?? startingRating;

  return ProfileView(
    name: names[uid] ?? saved[uid] ?? 'Unknown',
    isMe: uid == me,
    rank: played < placementMatches ? null : rankFor(current),
    status: played < placementMatches
        ? 'Unranked · ${placementMatches - played} '
              '${placementMatches - played == 1 ? 'game' : 'games'} left'
        : rating!.inactive
        ? 'Inactive'
        : null,
    streak: streakText(rating?.streak ?? 0),
    ratingTitle: '${mode == MatchType.singles ? 'Singles' : 'Doubles'} rating',
    rating: current.round().toString(),
    change: change,
    points: points,
    rankLines: [
      for (final rank in Rank.values)
        if (rank.minRating > minY && rank.minRating < maxY)
          RankLine(
            rating: rank.minRating.toDouble(),
            label: '${rank.label} · ${rank.minRating}',
          ),
    ],
    minY: minY,
    maxY: maxY,
    lastSessionFrom: from.toDouble(),
    wins: '${rating?.wins ?? 0}',
    draws: '${rating?.draws ?? 0}',
    losses: '${rating?.losses ?? 0}',
    matchCount: '${history.length}',
    days: _days(
      [
        for (final point in history.reversed)
          (byId[point.matchId]!, point.change.round()),
      ],
      names,
      uid,
    ),
    empty:
        'No ${mode == MatchType.singles ? 'singles' : 'doubles'} matches yet.',
  );
}

/// Groups newest-first matches by the day they were played. A match the
/// server has not stamped yet was just saved, so it counts as today.
List<MatchDay> _days(
  List<(Match, int)> matches,
  Map<String, String> names,
  String uid,
) {
  final days = <MatchDay>[];
  for (final (match, change) in matches) {
    final created = match.createdAt;
    final label = created == null ? 'Today' : formatDay(created);
    final line = matchLine(match, names, onTop: uid, change: change);
    if (days.isNotEmpty && days.last.label == label) {
      days.last.matches.add(line);
    } else {
      days.add(MatchDay(label: label, matches: [line]));
    }
  }
  return days;
}

/// A link can name someone who was never in the group. A player who left
/// still has their matches.
void requirePlayer(String uid, List<Member> members, List<Match> matches) {
  final known =
      members.any((member) => member.uid == uid) ||
      matches.any((match) => match.players.contains(uid));
  if (!known) throw const GroupException('Player not found.');
}

typedef ProfileKey = ({String groupId, String uid});

final profileProvider = FutureProvider.autoDispose
    .family<ProfileView, ProfileKey>((ref, key) async {
      final members = await ref.watch(membersProvider(key.groupId).future);
      final matches = await ref.watch(matchesProvider(key.groupId).future);
      requirePlayer(key.uid, members, matches);
      final ratings = await ref.watch(ratingsProvider(key.groupId).future);
      final mode = ref.watch(ratingModeProvider);
      return profileView(
        uid: key.uid,
        me: ref.watch(authStateProvider).value?.uid ?? '',
        mode: mode,
        members: members,
        matches: matches,
        rating: ratings[mode]?[key.uid],
      );
    });

/// Renames you everywhere: your saved name, then your copy in each group.
/// Two repositories, so this view model combines them.
class EditNameViewModel extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> save(String name) => _run(() async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    final trimmed = name.trim();
    await ref.read(authRepositoryProvider).updateName(uid, trimmed);
    final groups = ref.read(groupRepositoryProvider);
    final mine = await groups.watchMyGroups(uid).first;
    for (final member in mine) {
      await groups.updateMemberName(member.groupId, uid, trimmed);
    }
  });

  Future<void> _run(Future<void> Function() command) async {
    state = const AsyncLoading();
    try {
      await command();
      if (!ref.mounted) return;
      state = const AsyncData(null);
    } catch (error, stackTrace) {
      if (!ref.mounted) return;
      state = AsyncError(error, stackTrace);
    }
  }
}

final editNameViewModelProvider =
    AsyncNotifierProvider.autoDispose<EditNameViewModel, void>(
      EditNameViewModel.new,
    );
