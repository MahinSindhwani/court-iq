import 'package:courtiq/data/repositories/firebase_session_repository.dart';
import 'package:courtiq/data/repositories/session_repository.dart';
import 'package:courtiq/domain/models/app_user.dart';
import 'package:courtiq/domain/models/session.dart';
import 'package:courtiq/ui/auth/view_models/auth_state_view_model.dart';
import 'package:courtiq/ui/session/view_models/session_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('checkIn adds the friend to the open session', () async {
    final repository = FakeSessionRepository()
      ..sessions['g1'] = [
        Session(
          id: 's1',
          startedBy: 'alice',
          startedAt: DateTime(2026, 11, 26),
          open: true,
          checkedIn: const ['alice'],
          onBreak: const [],
        ),
      ];
    final container = ProviderContainer(
      overrides: [
        sessionRepositoryProvider.overrideWithValue(repository),
        authStateProvider.overrideWith(
          (ref) => Stream.value(const AppUser(uid: 'alice', email: 'a@b.ca')),
        ),
      ],
    );
    addTearDown(container.dispose);
    // The Session screen keeps these loaded; the test does the same.
    container.listen(authStateProvider, (_, _) {});
    container.listen(openSessionProvider('g1'), (_, _) {});
    container.listen(sessionViewModelProvider('g1'), (_, _) {});
    await container.read(authStateProvider.future);
    await container.read(openSessionProvider('g1').future);

    await container
        .read(sessionViewModelProvider('g1').notifier)
        .checkIn('dev');

    expect(container.read(sessionViewModelProvider('g1')).hasError, isFalse);
    expect(repository.sessions['g1']!.single.checkedIn, ['alice', 'dev']);
  });

  test('formatDay writes the short weekday and month', () {
    expect(formatDay(DateTime(2026, 11, 26)), 'Thu, Nov 26');
  });
}
