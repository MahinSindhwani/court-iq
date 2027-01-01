# Architecture

Court IQ uses MVVM: view → view model → repository → service. State is Riverpod, navigation is go_router, and Firebase is imported only in `lib/data/services/` and `lib/main.dart`.

## Rules

1. Each screen or feature has a view and its own view model (a Riverpod `Notifier` or `AsyncNotifier`).
2. Views hold widgets and only view logic: show or hide, layout, animation, simple navigation.
3. View models hold the view's state and expose commands. They never use `BuildContext` or create widgets. Formatting data for the screen (a `DateTime` as "Nov 26", a rating change as "+9") happens in the view model; views show ready-made values.
4. All app data goes through a repository, the single owner of that data: an abstract class with a fake (in-memory) and a Firebase version. Views never call repositories.
5. Services wrap outside data sources, one per Firebase product: `AuthService` and `FirestoreService`. They hold no state.
6. Allowed calls: view → view model → repository → service. A repository never calls another repository; when a feature needs data from two, its view model combines them.
7. Every route's page is wrapped in `AuthGate`, which shows the sign-in screen in its place while signed out. There is no router redirect, so the address survives a reload and a sign-in.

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

**Repository**: an abstract class and an in-memory fake in `group_repository.dart`; the Firebase version in `firebase_group_repository.dart` takes its service in the constructor, knows the paths and field names, returns domain models, and turns errors into short messages. The provider gives the Firebase version; tests override it with the fake.

```dart
abstract class GroupRepository {
  Stream<List<Member>> watchMembers(String groupId);
}

class FakeGroupRepository implements GroupRepository {
  final members = <String, List<Member>>{};

  @override
  Stream<List<Member>> watchMembers(String groupId) =>
      Stream.value(members[groupId] ?? const []);
}
```

```dart
class FirebaseGroupRepository implements GroupRepository {
  FirebaseGroupRepository(this._service);

  final FirestoreService _service;

  @override
  Stream<List<Member>> watchMembers(String groupId) => _service
      .watchCollection('groups/$groupId/members')
      .map((maps) => maps.map(_toMember).toList());
}

final groupRepositoryProvider = Provider<GroupRepository>(
  (ref) => FirebaseGroupRepository(ref.watch(firestoreServiceProvider)),
);
```

**Live data**: a `StreamProvider` that watches `authStateProvider`, so it restarts after each sign-in. A group's data is wrapped in `ref.keepData`, which keeps it for 5 minutes after the last screen using it closes.

**Commands**: an `AsyncNotifier<void>` with the `_run` helper and `ref.mounted` checks. `.autoDispose` for forms.

**Pure logic** (validators, team balancer, score rules, rating engine) is top-level functions in the view model file that uses it. Pass in anything random (`Random`) or time-based (`DateTime now`) so tests are repeatable.

**Ratings** are needed by several screens. `ratingsProvider` and `computeRatings` live once in `ui/ranks/view_models/ratings_view_model.dart`, combine the match and session repositories, and the other view models watch that provider. Never copy the rating logic.

**Widgets**: `ConsumerWidget` or `ConsumerStatefulWidget`; async state with `.when(loading: ..., error: ..., data: ...)`; navigate with `context.go`. Small widgets; private `_Widget` classes for parts of a screen.

**Theme**: colours, text styles and shapes come only from `lib/ui/core/theme.dart` and the shared widgets in `ui/core` (`PlayerAvatar`, `RankBadge`, `DeltaChip`, `StreakMark`, `GroupNavBar`, `GroupTitle`, `MatchScoreboard`, `Loading`, `ErrorMessage`, `confirmDialog`). Screens never hard-code colours. The look is described in `DESIGN.md`.

**Tests**: pure functions directly; view models with a `ProviderContainer` that overrides the repository provider with the fake; repositories through their fake. Rules: one emulator test per allowed case in the access table, and a denied test for each case a user could try.
