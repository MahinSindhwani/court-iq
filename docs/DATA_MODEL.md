# Data model, access rules and algorithms

The domain models, the Firestore data model, the access table behind `firestore.rules`, and the algorithms for teams and ratings.

## Domain models (`lib/domain/models/`)

```
AppUser        uid, email
Group          id, name, adminId, inviteCode, createdAt
Member         uid, groupId, name, groupName, joinedAt
Session        id, startedBy, startedAt, endedAt?, open, checkedIn: List<String>, onBreak: List<String>
MatchType      enum: singles, doubles
SetScore       a, b
Match          id, sessionId, type, teamA, teamB, names: Map<String, String>,
               target, sets: List<SetScore>, recordedBy, createdAt?, stakeId?
MatchResult    enum: teamA, teamB, draw          // derived from sets
Rank           enum with label and minimum rating
PlayerRating   uid, rating, matches, wins, draws, losses, history, unranked, inactive, streak
RatingPoint    matchId, rating, change
Stake          id, sessionId, item, teamA, teamB, acceptedBy, createdBy, createdAt?, paid, matchId?
```

`names` keeps each player's name on the match, so a player who left still shows up. Screens prefer the current member name.

## Data model

| Path | Fields (type) | Created by |
|---|---|---|
| `users/{uid}` | `name` (string, 1–30, trimmed) | the user, at sign-up; a missing name shows as "Unknown" |
| `invites/{code}` | `groupId` (string), `groupName` (string) | the group's creator, in the batch that creates the group |
| `groups/{gid}` | `name` (string, 1–30), `adminId` (string), `inviteCode` (string, 6 letters), `createdAt` (timestamp), `openSessionId` (string or null: the one open session) | any signed-in user |
| `groups/{gid}/members/{uid}` | `uid` (string), `name` (string, 1–30), `groupName` (string), `joinedAt` (timestamp), `code` (string) | the user themselves, when creating or joining |
| `groups/{gid}/sessions/{sid}` | `startedBy` (string), `startedAt` (timestamp), `endedAt` (timestamp or null), `open` (bool), `checkedIn` (list of uids), `onBreak` (list of uids) | any member |
| `groups/{gid}/matches/{mid}` | `sessionId` (string), `type` (`singles` or `doubles`), `teamA`, `teamB` (lists of 1 or 2 uids), `names` (map uid → name), `target` (7, 11, 15 or 21), `sets` (list of 1–5 maps `{a: int, b: int}`), `recordedBy` (string), `createdAt` (timestamp), `stakeId` (string or null) | any member |
| `groups/{gid}/stakes/{id}` | `sessionId` (string), `item` (string, 1–40), `teamA`, `teamB` (lists of uids), `acceptedBy` (list of uids), `createdBy` (string), `createdAt` (timestamp), `paid` (bool), `matchId` (string or null) | a player in the stake |

The invite carries `groupName` because a user who is joining cannot read the group yet. Ratings and stake status are calculated from the match history and never stored. Region: `northamerica-northeast2`.

## Access table

Roles: **signed in** (any signed-in user), **self** (the uid in the path is yours), **member** (you have a member doc in the group), **admin** (`adminId` is you). Nobody who is signed out can read or write anything. "No" means every role is denied.

| Path | get | list | create | update | delete |
|---|---|---|---|---|---|
| `users/{uid}` | signed in | no | self; only `name`, 1–30, trimmed | self; only `name`, 1–30, trimmed | no |
| `invites/{code}` | signed in | no | the group's admin in the creating batch (`getAfter`), with the group's code and name | no | the admin, in the batch that deletes the group |
| `groups/{gid}` | member | no | signed in; `adminId == uid`, valid name and code, server time; its invite and admin member in the same batch, and the code not taken | admin; only `adminId`, and the new admin is a member. Or member; only `openSessionId`, together with its session: set when a new session starts in the same batch, cleared when that session ends in the same batch | admin; the invite and the admin's member doc are deleted in the same batch |
| `members/{uid}` | member; or self (to check before joining) | member; and your own docs through the collection-group query | self; `code` and `groupName` match the group (`getAfter`), `name` is your saved name (or "Unknown"), server time | self; only `name`, 1–30, and it must be your saved name | self if not the admin, or the admin when the same batch hands off or deletes the group; the admin for anyone else |
| `sessions/{sid}` | member | member | member; `startedBy == uid`, `open == true`, `endedAt == null`, server time, `checkedIn == [uid]`; no session open in the group, and the same batch sets the group's `openSessionId` to it | member, while open; only `open`, `endedAt`, `checkedIn`, `onBreak`; one player added at a time and only a member; on a break means checked in; closing stamps the server time and clears the group's `openSessionId` in the same batch | the admin, in the batch that deletes the group |
| `matches/{mid}` | member | member | member; `recordedBy == uid`, server time, into an open session, a valid match (below); every player a member with their member name in `names` and checked in to the session; `stakeId` null, or a stake from this session on exactly these teams with no match yet, which the same batch points at this match | the recorder within 5 minutes of `createdAt`: only `target` and `sets`, still a valid score | admin; or the recorder within 5 minutes of `createdAt` |
| `stakes/{id}` | member | member | a player in it, in the open session, every player checked in; `createdBy == uid`, server time, `acceptedBy` is every player, `paid == false`, `matchId == null`, item 1–40; teams of 1 or 2 members with nobody on both | member; only `matchId`, once, in the batch that creates that match. Or a winner of its match sets only `paid` to true | its creator before a match is played for it, while the session is open; the admin in the batch that deletes the group |

My groups uses a collection-group query on `members` where `uid == me`; `firestore.indexes.json` holds its index.

Deleting a group deletes every document under it by hand, because Firestore keeps subcollections when their parent is deleted. A batch holds at most 500 writes, so matches (which the admin can delete at any time) go first in chunks; members, sessions, stakes, the invite and the group go in one last batch, because their rules let the admin delete them only together with the group.

## Rules sketch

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
- Fair splits: every split with `gap <= minGap + 25`. Pick one at random (`Random` is passed in). Re-roll picks random players and a random split from everyone available, never the current teams; the rotation only decides the first suggestion. Fairness meter from the gap itself: Balanced up to 50, Uneven up to 150, then Cooked. Tap two players to swap them.

### Ratings (per player, per mode, starting at 1000)
Process the group's matches oldest first:

1. `RA`, `RB` = each team's average rating before the match.
2. `EA = 1 / (1 + 10^((RB - RA) / 400))`; `SA` = 1 win, 0.5 draw, 0 loss.
3. Closeness `M` (draws use `M = 1`):
   - `pointShare` = average over sets of `(w - l) / max(target, w)`.
   - `setShare` = `|setsA - setsB| / totalSets`.
   - `margin` = `pointShare` for one set, else `0.5 * setShare + 0.5 * pointShare`.
   - `M = clamp(0.6 + 0.8 * margin, 0.6, 1.4)`. 21–19 gives about 0.68; 21–5 about 1.21.
4. `delta = 48 * M * (SA - EA)` (K = 48, so a good night usually earns a rank). Team A gets `+delta`, team B `-delta`; teammates get the same.
5. Each player's multiplier: ×1.5 while they have fewer than 5 matches in this mode (placement); otherwise ×1.5 for the next 3 matches after missing 3+ sessions in a row (a session with at least one match in this mode where they played none). Both multipliers apply to draws too.
6. Win streak: a winner on 3+ wins in a row, counting this one, gets +3, added to that match's change. A draw or loss resets the streak to 0.
7. Keep doubles in the math; round only for display.

Unranked: fewer than 5 matches in the mode. Inactive: no match in the group's last 4 sessions that had matches in that mode.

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
/groups                                  My groups
/groups/new                              Create or join
/groups/:gid/session                     Session          bottom bar
/groups/:gid/session/teams               Team maker
/groups/:gid/session/teams/record        Record match
/groups/:gid/session/matches/:mid        Match result
/groups/:gid/session/matches/:mid/edit   Record match, editing the score
/groups/:gid/leaderboard                     Leaderboard      bottom bar
/groups/:gid/leaderboard/players/:uid        Profile of another player, Leaderboard tab selected
/groups/:gid/leaderboard/players/:uid/matches              Recent matches of another player
/groups/:gid/leaderboard/players/:uid/matches/:mid[/edit]  Match result from that list
/groups/:gid/leaderboard/players/:uid/head-to-head         Head-to-head of another player
/groups/:gid/profile                         Profile, your own   bottom bar
/groups/:gid/profile/matches                 Your recent matches
/groups/:gid/profile/matches/:mid[/edit]     Match result from that list
/groups/:gid/profile/head-to-head            Your head-to-head
/groups/:gid/profile/stakes                  Stakes, your own only
/groups/:gid/session/settings            Members and settings
```

The signed-out sign-in screen comes from `AuthGate`, which wraps every page.

## Tests

The Flutter tests run on the fake repositories:

- `AuthViewModel` sign-up and sign-in errors (fake `AuthRepository`)
- `CreateJoinViewModel` rejects a missing invite code; `generateCode`; My groups cards
- `GroupSettingsViewModel`: the admin leaving hands off to the earliest joiner; the last player leaving deletes the group
- `SessionViewModel.checkIn` with a `ProviderContainer` and the fake repository
- `fairSplits`, `pickSplit` (seeded `Random`), rotation
- `isValidSet`, `matchResult`
- `canEdit` at 4:59 and 5:01
- `computeRatings`, `rankFor` boundaries
- `profileView`, `EditNameViewModel` renames you in every group
- `sortLeaderboard`: rating, then matches, then name
- `headToHead`, streak bonus
- `stakeStatus`, `stakesView`, `StakeViewModel.markPaid`

Security Rules tests live in `test/rules/` (`@firebase/rules-unit-testing`, Firestore emulator): one test per allowed case in the access table and a denied test for each case a user could try. Every change to `firestore.rules` adds its tests.

Every write the app makes, the rule that checks it, and the requests the rules block are listed in [`SECURITY.md`](SECURITY.md).
