# Court IQ

Court IQ is a Flutter + Firebase Android app for a group of friends who play badminton. It makes fair singles or doubles teams, records matches set by set, and gives every player an Elo-style rating and rank.

This is my COMP 4768 (MUN, Fall 2026) course project. It is graded against the approved proposal, so build what the issues say and nothing more.

- The plan and every issue: GitHub issue #19 (pinned) and its linked issues. Each issue lists its tasks, decisions, rules and tests.
- Data model, rules and algorithms: `docs/PLAN.md`
- Product design, visual design and edge cases: `docs/DESIGN.md`

## Hard requirements from the course (never break these)

1. MVVM with views, view models, repositories and services, in the folders below.
2. **Firebase is imported only in `lib/data/services/`** (and `lib/main.dart` to initialise it). Never under `lib/ui/`, `lib/domain/` or `lib/data/repositories/`.
3. go_router for navigation, Riverpod 3 for state.
4. Firebase Authentication, Cloud Firestore and Security Rules. `firestore.rules` is committed and matches every write the app makes. No Firebase Storage.
5. fl_chart is the feature learned on my own: the rating chart on the profile.
6. At least 3 unit or widget tests for view models or repositories. `flutter test` passes.
7. Runs on a Pixel 9a emulator and a physical Pixel phone. Android is the only target; the other platform folders are left untouched.
8. The instructor scans the code for security holes with coding agents. Never trust the client: every write is checked by Security Rules.

## Stack

- Dart `^3.13.3`; `firebase_core ^5.2.0`, `firebase_auth ^7.1.0`, `cloud_firestore ^7.2.0`, `flutter_riverpod ^3.5.0`, `go_router ^18.1.4`, `fl_chart ^1.3.2`; dev: `flutter_test`, `flutter_lints ^6.0.0`.
- Ask before adding any other package. Fonts and icons are assets, not packages.

## Folders

```
lib/
  main.dart                  Firebase.initializeApp, ProviderScope, AuthGate
  firebase_options.dart      from flutterfire configure
  routing/router.dart        every route in one GoRouter
  data/
    services/                the only Firebase code: auth_service.dart, firestore_service.dart
    repositories/            maps <-> domain models; no Firebase imports
  domain/models/             plain Dart classes and enums
  ui/
    core/                    theme.dart and shared widgets
    <feature>/view_models/   providers, notifiers and pure logic
    <feature>/widgets/       screens and their private pieces
test/                        mirrors lib/ paths
```

Features: `auth`, `groups`, `settings`, `session`, `teams`, `record`, `match`, `ranks`, `profile`, `head_to_head`, `stakes`.

## Reference repos

My earlier assignments are the style guide. When unsure about naming, structure or style, look there first. Read them; never edit them or copy code unchanged.

- `E:\CS4768\Assignment3\comp4768-a3-msindhwani`: the main template (Firebase repositories, `AuthGate`, `authStateProvider`, `StreamProvider` live data, the `_run` command pattern, `firestore.rules`, Git history).
- `E:\CS4768\Assignment2\comp4768-a2-msindhwani`: course folder layout, go_router nested routes, `AsyncNotifier` forms with validators.

This project adds one layer A3 does not have: `data/services/`.

## Architecture rules (L10, L11)

1. Each screen or feature has a view and its own view model.
2. Views hold widgets and only view logic: show or hide, layout, animation, simple navigation.
3. View models hold the view's state and expose commands. They never use `BuildContext` or create widgets. Formatting data for the screen (a `DateTime` as "Nov 26", a rating change as "+9") happens in the view model; views show ready-made values.
4. All app data goes through a repository, the single owner of that data. Views never call repositories.
5. Services wrap outside data sources, one per Firebase product: `AuthService` and `FirestoreService`. They hold no state.
6. Allowed calls: view → view model → repository → service. A repository never calls another repository; when a feature needs data from two, its view model combines them.

## Code patterns

**Service**: the only place with Firebase types. `FirestoreService` takes document and collection paths, returns `Future`s and `Stream`s of plain maps (with `id`, and `Timestamp`s turned into `DateTime`), and never snapshots. Fields named in `serverTime` get `FieldValue.serverTimestamp()`.

```dart
class FirestoreService {
  final _db = FirebaseFirestore.instance;

  Stream<List<Map<String, dynamic>>> watchCollection(String path) => _db
      .collection(path)
      .snapshots()
      .map((snapshot) => snapshot.docs.map(_toMap).toList());
}

final firestoreServiceProvider = Provider<FirestoreService>(
  (ref) => FirestoreService(),
);
```

**Repository**: takes its service in the constructor (dependency injection, L10), knows the paths and field names, returns domain models, and turns errors into short messages. Tested with an in-memory fake (`class FakeFirestoreService implements FirestoreService`).

```dart
class GroupRepository {
  GroupRepository(this._service);

  final FirestoreService _service;

  Stream<List<Member>> watchMembers(String groupId) => _service
      .watchCollection('groups/$groupId/members')
      .map((maps) => maps.map(_toMember).toList());
}

final groupRepositoryProvider = Provider<GroupRepository>(
  (ref) => GroupRepository(ref.watch(firestoreServiceProvider)),
);
```

**Live data**: a `StreamProvider` that watches `authStateProvider`, so it restarts after each sign-in.

**Commands**: an `AsyncNotifier<void>` with the `_run` helper and `ref.mounted` checks, as in A3. `.autoDispose` for forms.

**Pure logic** (validators, team balancer, score rules, rating engine) is top-level functions in the view model file that uses it, like `filterListings` in A3. Pass in anything random (`Random`) or time-based (`DateTime now`) so tests are repeatable.

**Ratings** are needed by several screens. The course has no domain (use-case) layer, so `ratingsProvider` and `computeRatings` live once in `ui/ranks/view_models/ratings_view_model.dart`, combine the match and session repositories, and the other view models watch that provider. Never copy the rating logic.

**Widgets**: `ConsumerWidget` or `ConsumerStatefulWidget`; async state with `.when(loading: ..., error: ..., data: ...)`; navigate with `context.go`. Small widgets; private `_Widget` classes for parts of a screen.

**Theme**: colours, text styles and shapes come only from `lib/ui/core/theme.dart` and the shared widgets in `ui/core` (`PlayerAvatar`, `RankBadge`, `DeltaChip`, `GroupNavBar`, `Loading`, `ErrorMessage`). Screens never hard-code colours. The approved look is in `docs/DESIGN.md`.

## Beyond the lectures

These are not in the lectures or A1–A3 but are needed for features in the approved proposal. Use only these. When one is used for the first time, explain it in the PR in one or two lines so I can explain it in the video. Anything else not taught needs my OK first.

| What | Why |
|---|---|
| fl_chart | The feature learned on my own (rating chart). |
| Security Rules with `get()`, `exists()` and helper functions | Membership and admin checks; L22 only compares the user with the document. |
| Batched writes and `getAfter()` | Creating a group writes the group, its first member and its invite together. |
| Rules on time and fields (`request.time`, `duration`, `keys().hasOnly`, the set-score check) | The 5-minute undo, valid scores and closing gaps the security scan would find. |
| Collection-group query and `firestore.indexes.json` | My groups finds every group the user is a member of. |
| Riverpod `.family` providers | Most data belongs to one group or one player. |
| `firebase deploy --only firestore` | Publishes the committed rules instead of pasting them into the console (L22). |
| Tests with `flutter_test`, hand-written fakes and `ProviderContainer` overrides | The brief requires tests; there are no testing slides. Pure functions are tested directly, repositories with a fake `FirestoreService`, view models with a fake repository. No mocking packages. |
| `Clipboard`, `SegmentedButton`, `Random`, a bundled font, app icon PNGs, portrait lock | Small built-in Flutter and Dart features; no packages. |

## Style

- Clean, plain, readable code. Same naming and patterns everywhere.
- **Comments only where the logic is not obvious** (a rule, an algorithm step, a workaround). No comments that repeat the code, no section banners, no commented-out code.
- Messages shown to users are short sentences ending in a period.
- `dart format` on every changed file.

## Git

- Never commit to `main`. One issue = one branch `feature/<name>` (named in the issue), started from an up-to-date `main`.
- At least 3 meaningful commits per branch. Each commit is one change; the message starts with `Added`, `Moved`, `Fixed` or `Changed`, like `Added GroupRepository with create and join`.
- PR title: short, plain. PR body: the template in `.github/pull_request_template.md`, short bullets, `Closes #n`.
- **Never mention Claude, AI or an agent in commits, PRs or code. No `Co-Authored-By` lines.**
- Never merge PRs; I review and merge them on GitHub with a merge commit. Never force-push. Never commit `build/` or secrets beyond what flutterfire generates.
- If I catch a mistake you made, I may label the PR `agent-error`.

## Workflow (`/feature <issue>`)

1. Read the issue and the docs it touches. Create the branch from an up-to-date `main`.
2. List the files you will add or change, then **stop and wait for my OK**.
3. Build it in small commits.
4. Run `flutter analyze` (no issues), `flutter test` (passes), and check there are no Firebase imports outside `lib/data/services/` and `lib/main.dart`.
5. If `firestore.rules` changed, deploy it (`firebase deploy --only firestore`) and name the request it now blocks.
6. Push and open the PR. List what I should check by hand on the emulator and in the Firebase console.

If an issue is unclear or conflicts with the course requirements, stop and ask.

## Commands

```
flutter pub get
flutter analyze
flutter test
flutter run
firebase deploy --only firestore
flutter build apk --release
```
