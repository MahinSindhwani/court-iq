# Court IQ — Build plan

Code is due **Mon Dec 7, 11:59 p.m.** (project ZIP after `flutter clean`, release APK, repository URL). The video and the AI write-up are due Dec 8.

The task list lives in GitHub: issue #19 links every issue, in order. This file holds the data model, the access table (which becomes the Security Rules), and the algorithms the issues refer to. Inside each issue the build order follows the course `build-from-spec` skill: fake repository and screen with tests first, then Firebase, then rules with emulator tests.

## Scope

| # | Feature | Type | Issues |
|---|---|---|---|
| 1 | Accounts and groups: sign up with a name, sign in, groups, invite codes, remove member, hand off admin, leave | Core | #4 #5 #6 |
| 2 | Sessions: start or end, check in self or a friend, Take a break | Core | #7 |
| 3 | Team maker: singles or doubles, fair split, re-roll, swap, sit-out rotation | Core | #8 |
| 4 | Record a match: sets to 7/11/15/21, win by 2 with no cap, draws, 5-minute edit and delete by the recorder, admin delete | Core | #9 #10 |
| 5 | Ratings and ranks: Elo with closeness, draws, placement, back in form, 8 ranks | Core | #11 |
| 6 | Leaderboard and profile: toggle, Unranked, Inactive, any profile, rating chart (fl_chart), edit name | Core | #12 #13 |
| O1 | Head-to-head | Optional | #15 |
| O3 | Win streaks | Optional | #16 |
| O2 | Stakes | Optional | #17 |

Might add if there is time: forgot password, auto-ending sessions, reset invite code, rename group, dark mode, notifications, multiple courts, tournaments.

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

## Slices

Each slice is one GitHub issue and one branch: a flow a user can see, from the screen down to the repository, with its test. Inside a slice the order is: model, fake repository, view model, view, tests; then the Firebase repository; then rules and rules tests.

| Issue | Screens | View models | Repository methods | Tests | Done when |
|---|---|---|---|---|---|
| #3 Theme | preview | none | none | none | the preview matches the mockup |
| #4 Sign in | Sign in (1) | `AuthViewModel`, `authStateProvider` | `AuthRepository`: `authStateChanges`, `signUp(name, email, password)`, `signIn`, `signOut` | `AuthViewModel` errors, `validateName` | sign up on the emulator; `users/{uid}` has the name |
| #5 Groups | My groups (2), Create or join (3) | `myGroupsViewProvider`, `CreateJoinViewModel` | `GroupRepository`: `watchMyGroups`, `createGroup`, `joinWithCode`, `watchGroup`, `watchMembers` | join with a missing code | a second account joins with the code |
| #6 Group settings | Members and settings (11) | `GroupSettingsViewModel` | `removeMember`, `handOffAdmin`, `leaveGroup`, `deleteGroup` | the admin leaving hands off to the earliest joiner; the last player leaving deletes the group | the admin removes a member |
| #7 Sessions | Session (4) | `SessionViewModel` | `SessionRepository`: `watchOpenSession`, `watchSessions`, `startSession`, `endSession`, `checkIn`, `checkOut`, `setBreak` | `checkIn` with the fake | two accounts see check-ins live |
| #8 Team maker | Team maker (5) | `TeamMakerViewModel` | none new | `fairSplits`, `pickSplit`, rotation | teams re-roll and swap |
| #9 Record a match | Record match (6) | `RecordMatchViewModel` | `MatchRepository`: `watchMatches`, `addMatch` | `isValidSet`, `matchResult` | a valid match saves; 21–20 cannot |
| #10 Match result | Match result (7), Record match (6) to edit | `MatchResultViewModel` | `updateScore`, `deleteMatch` | `canEdit` at 4:59 and 5:01 | editing works within 5 minutes |
| #11 Ratings | none (feeds 5, 7, 8, 9) | `ratingsProvider` | none new | `computeRatings`, `rankFor` | ratings change after a match |
| #12 Leaderboard | Leaderboard (8) | `leaderboardProvider` | none new | `sortLeaderboard` order | ranks match the ratings |
| #13 Profile | Profile (9), Recent matches | `profileProvider`, `EditNameViewModel` | `AuthRepository.updateName`, `GroupRepository.updateMemberName` | `profileView`, renaming in every group | chart matches; rename shows in every group |
| #15 Head-to-head | Head-to-head | `headToHeadProvider` | none new | `headToHead` | records match the matches |
| #16 Win streaks | Leaderboard, Profile | `ratingsProvider` | none new | streak bonus | the flame shows at 3 wins |
| #17 Stakes | Stakes (10), parts of 5, 6 and 7 | `StakeViewModel`, `stakesViewProvider` | `StakeRepository`: `watchStakes`, `addStake`, `removeStake`, `markPaid` | `stakeStatus`, `stakesView` | a loser cannot mark paid |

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
6. Win streak (O3): a winner on 3+ wins in a row, counting this one, gets +3, added to that match's change. A draw or loss resets the streak to 0.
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
/groups                                  My groups (2)
/groups/new                              Create or join (3)
/groups/:gid/session                     Session (4)          bottom bar
/groups/:gid/session/teams               Team maker (5)
/groups/:gid/session/teams/record        Record match (6)
/groups/:gid/session/matches/:mid        Match result (7)
/groups/:gid/session/matches/:mid/edit   Record match (6), editing the score
/groups/:gid/leaderboard                     Leaderboard (8)      bottom bar
/groups/:gid/leaderboard/players/:uid        Profile (9) of another player, Leaderboard tab selected
/groups/:gid/leaderboard/players/:uid/matches              Recent matches of another player
/groups/:gid/leaderboard/players/:uid/matches/:mid[/edit]  Match result (7) from that list
/groups/:gid/leaderboard/players/:uid/head-to-head         Head-to-head (O1) of another player
/groups/:gid/profile                         Profile (9), your own   bottom bar
/groups/:gid/profile/matches                 Your recent matches
/groups/:gid/profile/matches/:mid[/edit]     Match result (7) from that list
/groups/:gid/profile/head-to-head            Your head-to-head (O1)
/groups/:gid/profile/stakes                  Stakes (10), your own only
/groups/:gid/session/settings            Members and settings (11)
```

The signed-out sign-in screen (1) comes from `AuthGate`, not the router, as in A3.

## Tests

Written in the same branch as the code they test, on the fake repositories. At least 3 must pass; the plan has more:

| Test | Issue |
|---|---|
| `AuthViewModel` sign-up and sign-in errors (fake `AuthRepository`) | #4 |
| `CreateJoinViewModel` rejects a missing invite code; `generateCode`; My groups cards | #5 |
| `GroupSettingsViewModel`: the admin leaving hands off to the earliest joiner; the last player leaving deletes the group | #6 |
| `SessionViewModel.checkIn` with a `ProviderContainer` and the fake repository | #7 |
| `fairSplits`, `pickSplit` (seeded `Random`), rotation | #8 |
| `isValidSet`, `matchResult` | #9 |
| `canEdit` at 4:59 and 5:01 | #10 |
| `computeRatings`, `rankFor` boundaries | #11 |
| `profileView`, `EditNameViewModel` renames you in every group | #13 |
| `sortLeaderboard`: rating, then matches, then name | #12 |
| `headToHead`, streak bonus | #15 #16 |
| `stakeStatus`, `stakesView`, `StakeViewModel.markPaid` | #17 |

Security Rules tests live in `test/rules/` (`@firebase/rules-unit-testing`, Firestore emulator): one test per allowed case in the access table and a denied test for each case a user could try. Each issue that changes `firestore.rules` adds its tests.

Every write the app makes, the rule that checks it, and the requests the rules block are listed in `docs/SECURITY.md`.
