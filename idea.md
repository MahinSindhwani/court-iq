# Court IQ

## Problem
A group of friends plays badminton most weeks. Picking fair teams takes time and causes arguments, nobody keeps track of results, and nobody knows who is improving.

## Idea
Court IQ makes fair singles or doubles teams from the players who checked in, records each match set by set, and gives every player an Elo-style rating and one of 8 ranks that change after every match. Any small badminton group or club can use it.

## Users
- Player: joins groups with an invite code; starts or ends sessions and checks in; makes teams; records matches; views any profile and the leaderboard.
- Group admin: everything a player can do, plus removing members, deleting any match, handing off the admin role and deleting the group.

## Must have
- Accounts and groups: email sign-in with a name, create a group or join with a 6-letter code, remove members, hand off admin.
- Sessions: start or end, check in yourself or a friend, take a break.
- Team maker: fairest singles or doubles split, random among fair splits, re-roll, swap, sit-out rotation.
- Record a match: sets to 7, 11, 15 or 21, win by 2, draws, 5-minute undo, admin delete.
- Ratings and ranks: Elo with closeness, placement, back in form, 8 ranks.
- Leaderboard and profile with a rating chart (fl_chart).
- Optional: head-to-head, win streaks, stakes.

## Not in version 1
Forgot password, auto-ending sessions, reset invite code, rename a group, double or nothing on stakes, dark mode, notifications, multiple courts, tournaments.

## Tech
Flutter, go_router, Riverpod, course MVVM, Firebase Auth, Cloud Firestore. Android, plus web for quick checks.
