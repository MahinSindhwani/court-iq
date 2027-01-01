<img src="docs/images/logo.svg" alt="Court IQ logo" width="120">

# Court IQ

Court IQ is a Flutter + Firebase app for groups of friends who play badminton together, on iPhone, Android and the web. It makes fair teams, records every match set by set, and gives everyone a rating and a rank.

This was my own idea, first built as a university course project; I moved it to this repo to keep working on it.

## Features

- **Accounts and groups**: sign up with email and password, create a group or join one with a 6-letter invite code. The admin can remove players, hand over admin or delete the group.
- **Sessions**: one open session per group for a night at the court. Players check themselves in, can check in friends without the app, and can take a break.
- **Team maker**: picks who plays next so nobody sits out twice in a row, then splits them into the fairest singles or doubles teams by rating, with re-roll and swap.
- **Record matches**: scores set by set (7, 11, 15 or 21 points, win by 2). The recorder can fix the score for 5 minutes.
- **Ratings and ranks**: separate Elo-style singles and doubles ratings. New players are Unranked until 5 matches; players who stop playing show as Inactive.
- **Leaderboard and profiles**: the group's rankings, and each player's record, recent matches and rating chart (fl_chart).
- **Head-to-head**: your record against each opponent, and in doubles with each partner.
- **Win streaks**: a flame for 3 or more wins in a row, with a small rating bonus.
- **Stakes**: a friendly bet on a match that everyone agrees to. The losers owe the winners, only the winner can mark it paid, and a draw cancels it. No money goes through the app.

## Architecture

MVVM: view → view model → repository → service.

```
lib/
  main.dart                  Firebase, ProviderScope
  app.dart                   Theme, router, sign-out
  routing/router.dart        every route (go_router)
  data/
    services/                the only Firebase code: AuthService, FirestoreService
    repositories/            an abstract class and an in-memory fake per repository,
                             and the Firebase version
  domain/models/             plain Dart models
  ui/
    core/                    theme and shared widgets
    <feature>/view_models/   Riverpod providers, notifiers and pure logic
    <feature>/widgets/       screens
test/                        Flutter tests, mirroring lib/
test/rules/                  Security Rules tests on the Firestore emulator
```

Every write is checked by Firestore Security Rules (`firestore.rules`), so the app is never trusted.

## Status

Work in progress. What's next is in the [roadmap](docs/DESIGN.md#roadmap).

| Platform | Status |
|---|---|
| Android | Working |
| Web | Runs in the browser; adding it to the iPhone home screen is in progress |
| iOS | In progress; Firebase is set up, but it hasn't been run on an iPhone yet |

## Run

```
flutter pub get
flutter run                      # connected phone, emulator or simulator
flutter run -d chrome            # web
flutter build apk --release      # Android
flutter build web --wasm         # web
firebase deploy --only hosting   # puts build/web online
```

## Test

```
flutter analyze
flutter test                     # view models and logic, on the fake repositories

npm --prefix test/rules install  # once
firebase emulators:exec --only firestore "npm --prefix test/rules test"   # needs Java 21+
```

## Docs

- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md): layers, rules and code patterns
- [`docs/DATA_MODEL.md`](docs/DATA_MODEL.md): data model, access rules and algorithms
- [`docs/DESIGN.md`](docs/DESIGN.md): product and visual design, edge cases
- [`docs/SECURITY.md`](docs/SECURITY.md): every write, the rule that checks it, and known limits
