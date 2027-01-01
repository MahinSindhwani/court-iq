<img src="docs/images/logo.svg" alt="Court IQ logo" width="120">

# Court IQ

Fair teams, match scores and ratings for friends who play badminton together.

**Try it: [courtiq.msindhwani.dev](https://courtiq.msindhwani.dev)**, on a phone or a computer.

## Why I made it

Court IQ started as a university course project. We each had to work individually, come up with our own app idea, and use AI coding agents to help build it.

This was my idea, and I made it for my friend group. We play badminton together, and I wanted fair teams, a record of who won, and a reason to play one more match. I hope other people who love playing with their friends can use it too.

The course is over, and I'm carrying on with it as a personal project. I moved it here with its full history, so older commits still have some course-related files and notes.

## How to use it

1. **Open [courtiq.msindhwani.dev](https://courtiq.msindhwani.dev)** and create an account.
2. **Create a group** and send your friends its 6-letter code, or join a friend's group with theirs.
3. **Start a session** when you get to the court. Everyone checks in on their own phone, or you check them in. They need an account and to be in the group.
4. **Make teams.** The app picks who plays next and splits them into fair singles or doubles teams. Re-roll or swap players if you don't like them.
5. **Record the match.** Add the score of each set as you play or at the end.
6. **See who's on top** on the leaderboard, and end the session when you're done.

To keep it on an iPhone like an app, open it in Safari and tap **Share → Add to Home Screen**.

## How it works

- **Ratings:** everyone starts at 1000, with separate singles and doubles ratings. They work like chess ratings (Elo): beating a stronger team earns more, and a close match moves them less than a blowout. In doubles, the team's average counts.
- **Ranks:** you're unranked for your first 5 matches. After that your rating gives you a rank, from Shuttle Rookie up to Shuttle Legend.
- **Fair teams:** whoever sat out goes next, so nobody sits out twice in a row. Then the app picks the teams with the closest ratings.
- **Scores:** sets go to 7, 11, 15 or 21 points, win by 2. Whoever recorded a match has 5 minutes to fix it.
- **Profiles:** your rating over time, recent matches, win streaks, and your record against each opponent and with each partner.
- **Stakes:** a friendly bet on a match, like a protein bar. The app remembers who owes whom; no money goes through it.

The full rules are in [`docs/DESIGN.md`](docs/DESIGN.md).

## What's next

- **Easier to join:** invite links, Google sign-in, password reset, and guest players for friends without an account
- **Better nights:** a recap to share in the group chat, an "up next" queue, and more than one court at a time
- **An iPhone app**, once the web version has been used for a while
- **Later:** tournaments and other game modes

Everything planned is in the [issues](https://github.com/MahinSindhwani/court-iq/issues/14). Ideas and bug reports are welcome there.

| Platform | Status |
|---|---|
| Web | Live, and can be added to the iPhone home screen |
| Android | Runs from source; not in the Play Store |
| iPhone | Planned; the web version works until then |

# For developers

Built with Flutter and Firebase.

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
