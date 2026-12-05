# Security

How Court IQ keeps its data safe, for the video and the write-up. The rules are in `firestore.rules` and their tests in `test/rules/`.

## The idea

The app is never trusted. Anyone can skip the app and send requests straight to Firestore with their own sign-in, so every read and write is checked by Security Rules on Google's servers. A rule checks three things:

1. **Who** is asking: signed in, the user themselves, a member of the group, or the group's admin.
2. **What** they write: only the expected fields (`keys().hasOnly`, `diff().affectedKeys().hasOnly`), with the right types and sizes (names 1–30 characters, at most 5 sets, teams of 1 or 2).
3. **When**: times come from the server (`request.time`), never from the phone, so the 5-minute edit window can't be faked.

Some writes only make sense together, so the app sends them as one batch and the rules look at the result of the whole batch (`getAfter`, `existsAfter`). For example, a group, its first member and its invite are created together, and starting a session also marks it as the group's open session.

## Every write and the rule that checks it

| What you do in the app | Documents written | The rule checks |
|---|---|---|
| Sign up | `users/{uid}`: `name` | It's your own doc; only `name`, 1–30 characters |
| Edit your name | `users/{uid}`, then `groups/*/members/{uid}`: `name` | Your own docs; only `name`; the group copy must equal your saved name |
| Create a group | One batch: `groups/{gid}`, `members/{you}`, `invites/{code}` | You are the admin; valid name and code; the code isn't taken by another group; server time; no open session yet |
| Join with a code | `groups/{gid}/members/{you}` | Your own doc; the code matches the group; your saved name; server time |
| Remove a member | Delete `members/{uid}` | Only the admin, and not themselves |
| Hand off admin | `groups/{gid}`: `adminId` | Only the admin; only `adminId`; the new admin is a member |
| Leave the group | One batch: hand off if you're the admin, delete `members/{you}` | The admin can only leave in a batch that hands off or deletes the group |
| Delete the group | The matches in chunks, then one batch: every member, session and stake, the invite, the group | Only the admin; the invite and the admin's member doc go in the same batch |
| Start a session | One batch: `sessions/{sid}`, `groups/{gid}`: `openSessionId` | A member; you are checked in alone; server time; **no session is open**, and the group now points at this one |
| Check in, check out, take a break | `sessions/{sid}`: `checkedIn`, `onBreak` | A member; the session is open; one player added at a time, and only a member; no one listed twice; a break only for someone checked in |
| End a session | One batch: `sessions/{sid}`: `open`, `endedAt`, `groups/{gid}`: `openSessionId` | A member; server time; the group no longer points at it (the same batch clears the pointer); an ended session never changes again |
| Record a match | `matches/{mid}`; for a stake, one batch with `stakes/{id}`: `matchId` | A member; recorded by you; server time; into the open session; a valid score; teams of the right size with nobody on both; **every player checked in**; each player's real member name. A stake must be from this session, on exactly these teams, with no match yet, and the same batch points it at this match |
| Edit a score | `matches/{mid}`: `target`, `sets` | Only the recorder, while still a member, within 5 minutes of the server's save time; only the score; still valid |
| Delete a match | Delete `matches/{mid}` | The admin at any time, or the recorder within 5 minutes |
| Add a stake | `stakes/{id}` | A player in it; added by you; server time; into the open session; **every player checked in**, and every player in `acceptedBy`; not paid, no match; item 1–40; teams of 1 or 2 members with nobody on both |
| Remove a stake | Delete `stakes/{id}` | Only the player who added it, before a match is played for it, while the session is open |
| Mark a stake paid | `stakes/{id}`: `paid` | Only `paid`, once; you are on the team that won more sets in the stake's own match |

**Reads:** only members read a group and everything in it. Your own member docs can be found across groups (My groups). An invite can be read by code but never listed, so the only way into a group is knowing its code. A user's name can be read by uid but users can't be listed.

## Requests the rules block (for the video)

Each one has an emulator test with this name in `test/rules/`.

| Someone tries to… | Blocked by | Test |
|---|---|---|
| Save a score that can't happen, like 21–20 or 23–15 at 21 | The set-score check (`validSet`) | `21-20 is not a finished set`, `23-15 is past the target` |
| Delete or edit a match after 5 minutes | `request.time < createdAt + 5 minutes` | `the recorder cannot delete after 5 minutes`, `the recorder cannot edit after 5 minutes` |
| Read a group they're not in | Membership check (`isMember`) | `a non-member cannot read the group` |
| Make themselves admin | Only the admin changes `adminId` | `a member cannot make themselves admin` |
| Start a second session while one is open | The group's `openSessionId` | `a session cannot be started while another is open` |
| Record a match against someone who isn't at the session | Every player must be checked in | `a match cannot include a player who is not checked in` |
| Use a different name in one group | The member name must equal the saved name | `a member cannot use a name other than their saved name` |
| Join without the code | The code must match the group's | `a user cannot join with a wrong code` |
| Fake the time a match was saved | Times must be the server's | `a match cannot set its own time` |
| List every group's invite code | Invites can be read one at a time but not listed | `nobody can list the invites` |
| Mark a stake paid as the loser | The winners come from the stake's match | `a loser cannot mark their own stake paid` |
| Point a stake at a different match to change who won | A stake gets its match once, in the batch that saves it | `a stake cannot be pointed at a match on its own`, `marking paid cannot change the match or anything else` |

To show one live, run the rules tests (below) and point at the test, or try the request in the Firebase console's Rules Playground.

## Fixed in the security check (#14)

- **Two sessions open at once.** Before, two people tapping Start at the same moment (or anyone writing directly) could open two sessions, splitting check-ins and matches. Now the group stores its one open session (`openSessionId`). Starting a session must set it in the same batch while it's empty, and ending the session must clear it. Rules can't search for other open sessions, so this pointer is how they know.
- **Matches with players who aren't there.** Before, any member could record a match between any members in one step, for example fake wins against someone at home to lower their rating. Now every player in a new match must be checked in to the session. Someone determined could still check a friend in first (a designed feature), so this makes faking a match take extra steps that everyone can see in the session, rather than making it impossible; see Known limits.

## Fixed in the stakes check (#17)

- **Choosing which match a stake counts.** At first, Mark paid sent the match id, and two matches could name one stake, so a winner of either could pick the result that suited them. Now a stake gets exactly one match, in the batch that saves that match, and Mark paid reads the match from the stake.

## Known limits

Accepted on purpose, for a group of friends:

- **A modified app could delete a group without deleting every member doc.** Rules have no loops, so they can't check that every member is gone. The app always deletes everything in one batch; a left-over member doc only points at a group that no longer exists.
- **Any member can end the session or check out a friend.** This is by design (DESIGN.md), so the group isn't stuck when the starter leaves.
- **A recorded match is trusted once it's saved.** Members can record matches for others. A member could check in an absent friend, record a fake match against them, and check them out again; the rules can't tell this from a real match. It shows in the session for everyone, and the admin can delete the match at any time (the recorder within 5 minutes). Fully closing this would mean removing "check in a friend" (a feature in the approved proposal) or making opponents confirm every result; I kept the feature, which is why the auditor scored the rules 4 out of 5 rather than 5.
- **Groups made before #14 with a session already open** look like they have no open session, so one more could be started. Both can still be ended, and ending the old one once after the update fixes it for good.
- **The player holding the phone vouches for everyone.** A stake lists every player as agreed because they said so out loud; the rules can't check that. Each player sees it on the Team maker and Record match before the match, and the creator can remove it until then.
- **A score edit can change who owes after a stake is marked paid.** The recorder has 5 minutes to fix a score; the stake follows the new result.
- **A stake whose match the admin deletes can't be paid.** It shows as cancelled once the session ends.
- **Names can be read by uid.** Only names are stored, never emails.

## How it's tested

```
firebase emulators:exec --only firestore "npm --prefix test/rules test"
```

168 tests run against the local Firestore emulator: each allowed case, and a denied test for each thing a user could try. `flutter test` runs 35 tests of the pure logic, view models and shared widgets, on fake repositories. The rules were also checked with the course's `firebase-security-rules-auditor` skill. In #14 it scored them 4 out of 5, because of "A recorded match is trusted once it's saved" and the groups made before #14 (Known limits). In #17 it found the stake hole above, which was fixed; the stake limits above are accepted. A code review of the whole app found two more problems, both fixed: an old open session could get stuck open once a newer one started, and a match could fail to save with an unclear message if a player checked out before the score was saved (the app now says who checked out).
