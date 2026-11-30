# Court IQ — Build plan

Code is due **Mon Dec 7, 11:59 p.m.** (project ZIP after `flutter clean`, release APK, repository URL). The video and the AI write-up are due Dec 8.

The task list lives in GitHub: issue #19 links every issue, in order. This file holds the data model, rules and algorithms the issues refer to.

## Scope

| # | Feature | Type | Issues |
|---|---|---|---|
| 1 | Accounts and groups: sign up with a name, sign in, groups, invite codes, remove member, hand off admin, leave | Core | #4 #5 #6 |
| 2 | Sessions: start or end, check in self or a friend, Take a break | Core | #7 |
| 3 | Team maker: singles or doubles, fair split, re-roll, swap, sit-out rotation | Core | #8 |
| 4 | Record a match: sets to 7/11/15/21, win by 2 with no cap, draws, 5-minute undo, admin delete | Core | #9 #10 |
| 5 | Ratings and ranks: Elo with closeness, draws, placement, back in form, 8 ranks | Core | #11 |
| 6 | Leaderboard and profile: toggle, Unranked, Inactive, any profile, rating chart (fl_chart), edit name | Core | #12 #13 |
| O1 | Head-to-head | Optional | #15 |
| O3 | Win streaks | Optional | #16 |
| O2 | Stakes | Optional | #17 |

Might add if there is time: forgot password, auto-ending sessions, automatic admin handoff, reset invite code, rename or delete group, dark mode, notifications, multiple courts, tournaments.

## Domain models (`lib/domain/models/`)

```
AppUser        uid, email
Group          id, name, adminId, inviteCode, createdAt
Member         uid, name, groupName, joinedAt
Session        id, startedBy, startedAt, endedAt?, open, checkedIn: List<String>, onBreak: List<String>
MatchType      enum: singles, doubles
SetScore       a, b
Match          id, sessionId, type, teamA, teamB, names: Map<String, String>,
               target, sets: List<SetScore>, recordedBy, createdAt?, stakeId?
MatchResult    enum: teamA, teamB, draw          // derived from sets
Rank           enum with label and minimum rating
PlayerRating   uid, rating, matches, wins, draws, losses, history, unranked, inactive, streak
RatingPoint    matchId, rating, change
Stake          id, sessionId, item, teamA, teamB, acceptedBy, createdBy, createdAt, paid, matchId?, doubledFrom?
```

`names` keeps each player's name on the match, so a player who left still shows up. Screens prefer the current member name.

## Firestore

| Path | Fields | Read | Write |
|---|---|---|---|
| `users/{uid}` | name | signed in | only that user; name 1–30 chars |
| `invites/{code}` | groupId | signed in, `get` only | create: the group's admin, in the batch that creates the group |
| `groups/{gid}` | name, adminId, inviteCode, createdAt | members | create: signed in, `adminId == uid`. Update: admin, only `adminId`, new admin is a member |
| `groups/{gid}/members/{uid}` | uid, name, groupName, joinedAt, code | members; own docs through a collection-group query | create: own doc with `code == group.inviteCode`. Update: own doc, only `name`. Delete: yourself (not the admin) or the admin |
| `groups/{gid}/sessions/{sid}` | startedBy, startedAt, endedAt, open, checkedIn, onBreak | members | create: member, `startedBy == uid`. Update: member, only `open`, `endedAt`, `checkedIn`, `onBreak` |
| `groups/{gid}/matches/{mid}` | sessionId, type, teamA, teamB, names, target, sets, recordedBy, createdAt, stakeId | members | create: valid match (below). No update. Delete: recorder within 5 minutes, or the admin |
| `groups/{gid}/stakes/{id}` | sessionId, item, teamA, teamB, acceptedBy, createdBy, createdAt, paid, matchId, doubledFrom | members | create: a player in it, `acceptedBy == [uid]`. Update: accept (add only yourself), mark paid (only a winner of the linked match) |

Ratings and stake status are calculated from the match history and never stored. Region: `northamerica-northeast2`.

My groups uses a collection-group query on `members` where `uid == me`; `firestore.indexes.json` holds its index.

### Rules sketch

```
function signedIn() { return request.auth != null; }
function isMember(gid) {
  return exists(/databases/$(database)/documents/groups/$(gid)/members/$(request.auth.uid));
}
function isAdmin(gid) {
  return get(/databases/$(database)/documents/groups/$(gid)).data.adminId == request.auth.uid;
}
function validSet(s, t) {
  let w = s.a > s.b ? s.a : s.b;
  let l = s.a > s.b ? s.b : s.a;
  return s.a is int && s.b is int && l >= 0 && w >= t && w - l >= 2
      && (l >= t - 1 ? w - l == 2 : w == t);
}
// match create:
//   isMember(gid) && recordedBy == uid && createdAt == request.time
//   && the session is open && target in [7, 11, 15, 21]
//   && 1 <= sets.size() <= 5 && every set passes validSet (unrolled)
//   && team sizes match type && no player on both teams && every player is a member
// match delete:
//   isAdmin(gid) || (recordedBy == uid && request.time < createdAt + duration.value(5, 'm'))
```

Creating a group writes the group, its first member doc and its invite doc in one batch; those rules use `getAfter()`. Every create and update checks `keys().hasOnly(...)`, types and lengths.

**Requests to show blocked in the video:** saving 21–20, deleting someone else's match after 5 minutes, a non-member reading a group, a non-admin changing `adminId`.

## Algorithms

### Valid set (target `t`, winner `w`, loser `l`)
- `w >= t` and `w - l >= 2`.
- If `l >= t - 1`, the lead is exactly 2 (deuce, no cap). Otherwise `w == t`.
- At 21: 21–15 ok, 25–23 ok, 22–20 ok, 21–20 no, 23–15 no, 30–20 no.

### Match result
More sets won wins. Equal sets is a draw.

### Sit-out rotation
Checked-in players not on a break, ordered by: sat out the previous match first, then fewest matches this session, then random. Take 2 (singles) or 4 (doubles). With 3 players suggest singles; with 5, one sits out.

### Team balancer
- Doubles has 3 splits of 4 players; singles has 1.
- `gap = |avg(A) - avg(B)|` using ratings in that mode.
- Fair splits: every split with `gap <= minGap + 25`. Pick one at random (`Random` is passed in). Re-roll picks another fair split. Tap two players to swap them.

### Ratings (per player, per mode, starting at 1000)
Process the group's matches oldest first:

1. `RA`, `RB` = each team's average rating before the match.
2. `EA = 1 / (1 + 10^((RB - RA) / 400))`; `SA` = 1 win, 0.5 draw, 0 loss.
3. Closeness `M` (draws use `M = 1`):
   - `pointShare` = average over sets of `(w - l) / max(target, w)`.
   - `setShare` = `|setsA - setsB| / totalSets`.
   - `margin` = `pointShare` for one set, else `0.5 * setShare + 0.5 * pointShare`.
   - `M = clamp(0.6 + 0.8 * margin, 0.6, 1.4)`. 21–19 gives about 0.68; 21–5 about 1.21.
4. `delta = 32 * M * (SA - EA)`. Team A gets `+delta`, team B `-delta`; teammates get the same.
5. Each player's multiplier: ×2 while they have fewer than 5 matches in this mode (placement); otherwise ×1.5 for the next 3 matches after missing 3+ sessions in a row (a session with at least one match where they played none).
6. Win streak (O3): a winner on 3+ wins in a row, counting this one, gets +3.
7. Keep doubles in the math; round only for display.

Unranked: fewer than 5 matches in the mode. Inactive: no match in the group's last 4 sessions that had matches.

### Ranks

| Rank | Rating |
|---|---|
| Shuttle Legend | 1400+ |
| Court Commander | 1300–1399 |
| Smash Artist | 1200–1299 |
| Net Hunter | 1100–1199 |
| Drop Shot | 1000–1099 |
| Clear Hitter | 900–999 |
| Rally Starter | 800–899 |
| Shuttle Rookie | under 800 |

## Routes (`lib/routing/router.dart`)

```
/groups                                  My groups (2)
/groups/new                              Create or join (3)
/groups/:gid/session                     Session (4)          bottom bar
/groups/:gid/session/teams               Team maker (5)
/groups/:gid/session/record              Record match (6)
/groups/:gid/matches/:mid                Match result (7)
/groups/:gid/ranks                       Leaderboard (8)      bottom bar
/groups/:gid/players/:uid                Profile (9)          bottom bar (your own uid)
/groups/:gid/players/:uid/head-to-head   Head-to-head (O1)
/groups/:gid/stakes                      Stakes (10)
/groups/:gid/settings                    Members and settings (11)
```

The signed-out sign-in screen (1) comes from `AuthGate`, not the router, as in A3.

## Tests

Written in the same branch as the code they test. At least 3 must pass; the plan has more:

| Test | Issue |
|---|---|
| `AuthRepository` maps error codes to short messages (fake service) | #4 |
| `GroupRepository` rejects a missing invite code (fake service) | #5 |
| `SessionViewModel.checkIn` with a `ProviderContainer` and a fake repository | #7 |
| `fairSplits`, `pickSplit` (seeded `Random`), rotation | #8 |
| `isValidSet`, `matchResult` | #9 |
| `computeRatings`, `rankFor` boundaries | #11 |
| `headToHead`, streak bonus | #15 #16 |
