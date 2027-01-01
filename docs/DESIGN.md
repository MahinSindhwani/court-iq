# Design

Court IQ is a badminton app for a group of friends who play together. It makes fair singles or doubles teams, records matches set by set, and gives every player a rating and rank that change after each match. Players can also put a friendly stake on a match.

This file covers how the app behaves and how it looks. Ideas that aren't built yet are under [Roadmap](#roadmap). The data model and algorithms are in [`DATA_MODEL.md`](DATA_MODEL.md).

## Roles

The admin is a moderator, not a gatekeeper. Members can run a normal night without the admin.

| Action | Any member | Admin only |
|---|---|---|
| Start or end a session | Yes | |
| Check in yourself or a friend, take a break | Yes | |
| Make teams, swap players, record a match | Yes | |
| Fix the score of, or delete, your own match entry (within 5 minutes) | Yes | |
| Reset the invite code | Yes (later) | |
| Add, remove or settle stakes | Yes | |
| Delete any match | | Yes |
| Remove a member | | Yes |
| Delete the group | | Yes |
| Rename the group | | Yes (later) |
| Hand off the admin role | | Yes |

When the admin leaves, the member who joined earliest becomes admin. When the last player leaves, the group is deleted. The admin can also delete the group for everyone; this cannot be undone.

## Accounts and groups

- Sign up with a name, email and password; sign in with email and password. No forgot password.
- A name is 1–30 characters and can be changed later from your own profile; the change shows in every group.
- A person can be in many groups. Ratings, ranks and stakes are separate in each group.
- The person who creates a group becomes its admin. Others join with a 6-letter invite code (capital letters without I and O). The code has a copy button.
- My groups greets you by first name ("Hi, Mahin"). Each group's card shows its name, an Admin tag, up to 4 member avatars ("+1" for the rest) and the player count; a live session adds a green "Session live · 4 checked in · Open" strip, otherwise the card says when the group last played. With no groups it says "No groups yet" and "Create a group, or join one with a code from a friend."
- When a player leaves or is removed, their past matches stay, so nobody else's rating changes. They are hidden from the leaderboard and appear only as a name in old matches.

## Sessions

A session is one night at the court. Only one session can be open in a group at a time.

- Any member can start or end a session. (Later: it ends on its own after a few hours with no matches.)
- Players can check in or out at any time. Any member can check in a friend whose phone is dead.
- "Taking a break" keeps you checked in but skips you for the next games until you turn it off.
- Matches can only be recorded inside a session.
- A player missed a session if they did not play a match in it, even if they checked in.

## Making teams

One game runs at a time. The app proposes teams, and players can change them.

1. **Mode:** singles (2 players) or doubles (4 players).
2. **Who plays:** if more players are checked in than the game needs, the player who sat out last match plays first, then whoever has played the fewest games today. Nobody sits out twice in a row. Players on a break are skipped.
3. **Balance:** the app tries every split (3 for doubles) and picks the one with the closest average ratings.
4. **Mix it up:** if several splits are within 25 rating points of the fairest, it picks one at random, so partners change. This also covers a new group where everyone is at 1000.
5. **Re-roll or swap:** re-roll picks random teams from everyone available, never the same as the ones shown. The rotation only decides the first suggestion, so a re-roll can bring in anyone. A meter shows how fair the teams are from the gap between the team averages, like "Uneven · 142 Elo-point diff": Balanced up to 50 Elo points (level scale, green), Uneven up to 150 (warning triangle, coral tint), Cooked past that (fire, solid coral). Players can swap people by hand: tap one player, then another to swap them. Two players sitting out can't swap, so tapping the second moves the selection. Ratings still update normally.

With 3 players the app suggests singles with 1 sitting out; with 5, doubles with 1 sitting out. There is no 2 vs 1.

## Matches, sets and scoring

- A match is made of sets. The team that wins more sets wins.
- Players keep adding sets and stop when they want, so a match can be best of 1, 3 or 5.
- Each match picks a target of 7, 11, 15 or 21 points per set.
- A set is won by reaching the target with a 2-point lead, with no cap: 25–23 is a valid set at 21.
- If the sets are tied when the players stop (for example 1–1), the match is a draw.
- Any member can record a match while the session is open, so someone sitting out can keep score.
- Scores go in with − and + during play, or are typed in at the end.
- The Session screen lists today's matches and the profile lists recent matches. Tapping one opens its result, where the recorder can edit the score or delete it and the admin can delete it.
- Whoever recorded a match can fix its score (sets and points per set, not the players) or delete it for 5 minutes. After that, only the admin can delete it, and nobody can edit it.
- There is no opponent confirmation step. The 5-minute edit window and admin delete cover mistakes.

## Ratings and ranks

- Every player has a separate singles rating and doubles rating. Both start at 1000 and change once per match.
- Elo: beating a stronger side earns more. A draw counts as half a win.
- Close matches move ratings less. Sets decide first, then points as a share of the target, so 7-point and 21-point sets count the same. A 19–21 loss costs little.
- In doubles, both teammates get the same change.
- Placement: a new player's first 5 matches count 1.5 times, and they show as Unranked until then.
- The Session screen shows each checked-in player's better rank of the two, like "Drop Shot", or "Unranked" until either mode is ranked. Their profile shows each mode's rank and the games left until ranked.
- Back in form: after missing 3 or more sessions, a player's next 3 matches count 1.5 times.
- Win streak: from the 3rd win in a row, each win adds +3 on top of the normal change (singles and doubles count separately). A draw or loss resets it. Only winners get it, so it adds points over time; that is why it stays small.
- No rank shield: your rank always matches your rating.
- Ratings are calculated from the match history and never stored, so nobody can edit their own rating.
- K = 48 (chess uses 32), so a good night usually earns a new rank; closeness multiplier from 0.6 (very close) to 1.4 (blowout).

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

## Leaderboard, profiles and head-to-head

- The leaderboard ranks the group by singles or doubles rating. Each row shows rank, rating, matches played, and a coral flame with the count after the name for 3+ wins in a row (on the podium too, and "3-win streak" on your own line). A profile shows a "3-win streak" chip next to the rank badge.
- New players are Unranked until 5 matches. Players with no match in that mode's last 4 sessions are Inactive; their rating is kept, not lowered.
- Anyone in the group can open anyone's profile: rank, rating, wins, draws and losses, recent matches and a rating history chart.
- The chart's x-axis is the match number. Above it, a ticker shows the rating and the change since the last session (green up, coral down). Dashed lines mark the rank boundaries; touching a point shows the opponent and the change.
- Leaderboard order: rating, then matches played, then name. The top 3 stand on a podium.
- A profile links to Recent matches and Head-to-head. Both follow the profile's Singles / Doubles switch.
- Recent matches lists every match in that mode, newest first, under a heading for each day ("THU, NOV 26"). Each match shows the player's team on top, the winner in bold green and their rating change. Tapping one opens its result; Back returns to the list.
- Head-to-head shows a player's record against each opponent and, in doubles, with each partner: "4W · 1D · 2L" with a green, grey and coral bar and the number of matches, most played first. Anyone in the group can open anyone's, like the profile. A doubles match counts for both opponents and the partner.

## Stakes

A stake is a friendly bet on a match. The app only keeps a record; no money moves through it.

- A stake is free text, such as a protein bar, $5 or buying Tim's.
- One phone: the player holding it adds the stake on the Team maker and ticks that everyone in the match agreed out loud. Only they can remove it, before the match is played.
- Record match shows the stake with a "Play for the stake" switch, on by default, in case someone backs out.
- Each loser owes one stake. In doubles, a protein bar stake means 2 bars in total. The app says the losing team owes the winning team; the losers decide who pays whom.
- Only a winner can mark a stake as paid.
- A drawn match cancels its stake, and so does a session that ends without the match being played.
- Each player sees their own stakes from their profile: You owe, Owed to you and Settled. Each line names the other team's players with "or", because each loser pays one winner: "You owe Priya S. or Dev K."
- Double or nothing is left out for now.

## Edge cases

| Situation | What happens |
|---|---|
| A match's score is edited | Ratings recalculate with the new score. |
| A match is deleted | Ratings recalculate as if it never happened. Its stake is cancelled when the session ends. |
| A match with a stake ends in a draw | The stake is cancelled. |
| A player leaves or is removed | Their matches stay. They are hidden from the leaderboard. |
| The admin leaves | The member who joined earliest becomes admin. |
| The last player leaves | The group, its members and its invite are deleted. |
| Nobody ends the session | Later: it ends on its own after a few quiet hours. |
| Someone checks in but sits out all night | It counts as a missed session. |
| Weak signal at the gym | Firestore's offline cache keeps the app working and syncs later. Ratings need no transactions because they are calculated, not stored. |
| Odd number of players for doubles | The app suggests singles or doubles with someone sitting out. |

## Roadmap

Not built yet:

- **Accounts:** forgot password, Google sign-in, deleting your account, profile pictures
- **Groups:** invite links, guest players, reset the invite code, rename the group
- **Sessions:** end on their own after a few quiet hours, multiple courts at once, a court queue with "you're up next" notifications, a recap to share after the night
- **Game modes:** tournaments, king of the court, seeded round robin where top players skip round one
- **Ratings:** Valorant-style placement
- **Stakes:** double or nothing
- **Platforms:** an iPhone app
- **App:** an offline banner

## Visual design: "Clean court"

Every screen uses the same tokens and shared widgets.

| Token | Value |
|---|---|
| Background | `#F2F3F0` |
| Card | `#FFFFFF`, 16px radius, no shadow |
| Primary (court green) | `#1F6F4A`; tint `#DCEFE3` |
| Coral | fill `#E5674B`; text `#B23A21`, also the fill behind white text. Losses, rating drops, destructive actions |
| Text | `#1C1F1D`; secondary `#5A605C` |
| Contrast | 4.5:1 or more for text |
| Style | iOS: title bars, tab bar, switches, alerts, action sheets and icons. Presses dim instead of rippling |
| Movement | Pages slide in and swipe back from the left edge; tabs switch at once. No slide on a computer |
| Font | The iPhone's own in an iOS app, Inter on the web; tabular figures for numbers |
| Text sizes | 11 (tab labels), 12, 13, 15, 17, 20, 28, 34 (large titles), and 40 for a profile's rating |
| Page width | 640px at most, centred, on large screens |
| Tap targets | 44px or more for score steppers |
| Large text | Every page works up to double text size |
| Theme | Light and dark, following the device; portrait only |

In the dark:

| Token | Value |
|---|---|
| Background | `#000000`; `#1C1C1E` in a sheet |
| Card | `#1C1C1E`; `#2C2C2E` in a sheet |
| Primary | `#3DD68C`; tint `#12372A` |
| Coral | fill `#FF7A5F`; text `#FF8A73` |
| Text | `#F5F5F7`; secondary `#A6A6AD` |

Both sets of colours are in `lib/ui/core/theme.dart`. Widgets read them with `context.colors`.

Rank badges are tinted pills, with darker versions in the dark:

| Rank | Background | Text |
|---|---|---|
| Shuttle Legend | `#FBEFC8` | `#8A6200` |
| Court Commander | `#F9E1E3` | `#A3283A` |
| Smash Artist | `#ECE3F7` | `#6240A0` |
| Net Hunter | `#DCEFE3` | `#1F6F4A` |
| Drop Shot | `#E0EAF8` | `#2B5797` |
| Clear Hitter | `#DDF0EE` | `#1E6B66` |
| Rally Starter | `#E8EAEC` | `#4A5560` |
| Shuttle Rookie | `#F1E4DA` | `#7A4A2E` |

Shared pieces (in `lib/ui/core/`):

- `PlayerAvatar`: initials in a tinted circle, colour picked from the name.
- `PageScaffold`, `PageList` and `PageBottom`: line up the title, buttons and content in one column on every screen.
- `EmptyState`: an icon, a title and a hint when a page has nothing to show.
- `RankBadge`: the pills above.
- `DeltaChip`: `+9` in green or `−9` in coral.
- `GroupTabs`: the tab bar with Session, Leaderboard and Profile. It stays still while pages slide above it, and each tab keeps its page; tapping the open tab goes back to its first page. Profile is always your own; another player's profile opens from the Leaderboard with that tab still selected.
- Large titles: the main pages have one with the group's name underneath. It scrolls away and leaves a small title in the bar.
- `Segments`: the sliding switch, as in Singles and Doubles.
- `dialogs.dart`: alerts, action sheets and sheets.
- `StreakMark`: a coral flame with the win streak, after a name or as a chip.
- `MatchScoreboard`: a match as a scoreboard, each team on its own line with its points per set, the winner bold and green. Session lists today's matches with it; a profile lists recent matches with the player's team on top and their rating change.
- Team cards face each other around a dark "VS" circle; the player picked for a swap gets a green outline.
- Scores use large +/− steppers; an invalid set turns coral with a one-line reason and Save stays disabled.
- Unranked players show a progress bar to 5 games; inactive players are greyed out.
- App icon: a white and mint shuttle on a court-green gradient, the same on iOS, Android and the web. On Android it's an adaptive icon, so it fills the launcher's shape. The source is `images/logo.svg`. App label: Court IQ.
