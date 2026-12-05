import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  Timestamp,
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  serverTimestamp,
  setDoc,
  updateDoc,
  writeBatch,
} from 'firebase/firestore';

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-courtiq-matches',
    firestore: { rules: readFileSync('../../firestore.rules', 'utf8') },
  });
});

after(() => env.cleanup());

const players = [
  ['alice', 'Alice'],
  ['dev', 'Dev'],
  ['priya', 'Priya'],
  ['sam', 'Sam'],
];

// Alice (admin), Dev, Priya and Sam are in g1 and checked in to the open
// session s1; s0 has ended. Alice saved m1; Dev saved m3 just now and m4 6 minutes
// ago. Bob is in no group.
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    const now = Timestamp.now();
    await setDoc(doc(db, 'groups/g1'), {
      name: 'Smashers',
      adminId: 'alice',
      inviteCode: 'ABCDEF',
      createdAt: now,
    });
    for (const [uid, name] of players) {
      await setDoc(doc(db, `groups/g1/members/${uid}`), {
        uid,
        name,
        groupName: 'Smashers',
        joinedAt: now,
        code: 'ABCDEF',
      });
    }
    await setDoc(doc(db, 'invites/ABCDEF'), { groupId: 'g1', groupName: 'Smashers' });
    const session = {
      startedBy: 'alice',
      startedAt: now,
      checkedIn: players.map(([uid]) => uid),
      onBreak: [],
    };
    await setDoc(doc(db, 'groups/g1/sessions/s1'), { ...session, endedAt: null, open: true });
    await setDoc(doc(db, 'groups/g1/sessions/s0'), { ...session, endedAt: now, open: false });
    await setDoc(doc(db, 'groups/g1/matches/m1'), {
      ...singles(),
      recordedBy: 'alice',
      createdAt: now,
    });
    await setDoc(doc(db, 'groups/g1/matches/m3'), {
      ...singles(),
      recordedBy: 'dev',
      createdAt: now,
    });
    await setDoc(doc(db, 'groups/g1/matches/m4'), {
      ...singles(),
      recordedBy: 'dev',
      createdAt: Timestamp.fromMillis(now.toMillis() - 6 * 60 * 1000),
    });
  });
});

const as = (uid) => env.authenticatedContext(uid).firestore();
const newMatch = (uid) => doc(as(uid), 'groups/g1/matches/m2');

function singles(overrides = {}) {
  return {
    sessionId: 's1',
    type: 'singles',
    teamA: ['alice'],
    teamB: ['dev'],
    names: { alice: 'Alice', dev: 'Dev' },
    target: 21,
    sets: [{ a: 21, b: 15 }],
    recordedBy: 'alice',
    createdAt: serverTimestamp(),
    stakeId: null,
    ...overrides,
  };
}

const doubles = (overrides = {}) =>
  singles({
    type: 'doubles',
    teamA: ['alice', 'dev'],
    teamB: ['priya', 'sam'],
    names: { alice: 'Alice', dev: 'Dev', priya: 'Priya', sam: 'Sam' },
    ...overrides,
  });

const withSets = (...sets) => singles({ sets: sets.map(([a, b]) => ({ a, b })) });

describe('groups/{gid}/matches/{mid}', () => {
  test('a match cannot include a player who is not checked in', async () => {
    await env.withSecurityRulesDisabled((context) =>
      updateDoc(doc(context.firestore(), 'groups/g1/sessions/s1'), {
        checkedIn: ['alice'],
      }),
    );
    await assertFails(setDoc(newMatch('alice'), singles()));
  });

  test('a player can record singles', () =>
    assertSucceeds(setDoc(newMatch('alice'), singles())));

  test('a member who is not playing can record doubles', () =>
    assertSucceeds(
      setDoc(newMatch('priya'), doubles({ teamA: ['alice', 'dev'], recordedBy: 'priya' })),
    ));

  test('a non-member cannot record a match', () =>
    assertFails(setDoc(newMatch('bob'), singles({ recordedBy: 'bob' }))));

  test('a match cannot be recorded as someone else', () =>
    assertFails(setDoc(newMatch('dev'), singles())));

  test('a match cannot set its own time', () =>
    assertFails(setDoc(newMatch('alice'), singles({ createdAt: Timestamp.now() }))));

  test('a match cannot go into an ended session', () =>
    assertFails(setDoc(newMatch('alice'), singles({ sessionId: 's0' }))));

  test('a match cannot go into a missing session', () =>
    assertFails(setDoc(newMatch('alice'), singles({ sessionId: 'nope' }))));

  test('the session id cannot be a path', () =>
    assertFails(setDoc(newMatch('alice'), singles({ sessionId: 's1/x/y' }))));

  test('the target must be 7, 11, 15 or 21', () =>
    assertFails(
      setDoc(newMatch('alice'), singles({ target: 10, sets: [{ a: 10, b: 5 }] })),
    ));

  test('valid sets at 21: 21-15, 25-23 and 20-22', () =>
    assertSucceeds(setDoc(newMatch('alice'), withSets([21, 15], [25, 23], [20, 22]))));

  test('21-20 is not a finished set', () =>
    assertFails(setDoc(newMatch('alice'), withSets([21, 20]))));

  test('23-15 is past the target', () =>
    assertFails(setDoc(newMatch('alice'), withSets([23, 15]))));

  test('30-20 is past the deuce lead', () =>
    assertFails(setDoc(newMatch('alice'), withSets([30, 20]))));

  test('a bad fifth set is caught', () =>
    assertFails(
      setDoc(newMatch('alice'), withSets([21, 15], [21, 15], [15, 21], [15, 21], [21, 20])),
    ));

  test('a match needs 1 to 5 sets', async () => {
    await assertFails(setDoc(newMatch('alice'), singles({ sets: [] })));
    await assertFails(
      setDoc(newMatch('alice'), withSets([21, 1], [21, 1], [21, 1], [21, 1], [21, 1], [21, 1])),
    );
  });

  test('a set holds only a and b as whole numbers', async () => {
    await assertFails(
      setDoc(newMatch('alice'), singles({ sets: [{ a: 21, b: 15, c: 1 }] })),
    );
    await assertFails(setDoc(newMatch('alice'), singles({ sets: [{ a: 21.5, b: 15 }] })));
  });

  test('team sizes must match the type', async () => {
    await assertFails(setDoc(newMatch('alice'), doubles({ type: 'singles' })));
    await assertFails(
      setDoc(newMatch('alice'), singles({ type: 'doubles' })),
    );
  });

  test('nobody plays on both teams', () =>
    assertFails(
      setDoc(
        newMatch('alice'),
        singles({ teamB: ['alice'], names: { alice: 'Alice' } }),
      ),
    ));

  test('every player must be a member', () =>
    assertFails(
      setDoc(newMatch('alice'), singles({ teamB: ['bob'], names: { alice: 'Alice', bob: 'Bob' } })),
    ));

  test('names must be the members\' names', () =>
    assertFails(
      setDoc(newMatch('alice'), singles({ names: { alice: 'Alice', dev: 'The Champ' } })),
    ));

  test('a match cannot use a stake that does not exist', () =>
    assertFails(setDoc(newMatch('alice'), singles({ stakeId: 'st1' }))));

  test('no extra fields', () =>
    assertFails(setDoc(newMatch('alice'), singles({ winner: 'alice' }))));

  test('a member can read and list matches', async () => {
    await assertSucceeds(getDoc(doc(as('dev'), 'groups/g1/matches/m1')));
    await assertSucceeds(getDocs(collection(as('dev'), 'groups/g1/matches')));
  });

  test('a non-member cannot read or list matches', async () => {
    await assertFails(getDoc(doc(as('bob'), 'groups/g1/matches/m1')));
    await assertFails(getDocs(collection(as('bob'), 'groups/g1/matches')));
  });

  const fixScore = (uid, mid, score = { target: 11, sets: [{ a: 11, b: 9 }] }) =>
    updateDoc(doc(as(uid), `groups/g1/matches/${mid}`), score);

  test('the recorder can fix the score within 5 minutes', () =>
    assertSucceeds(fixScore('dev', 'm3')));

  test('the recorder cannot edit after 5 minutes', () =>
    assertFails(fixScore('dev', 'm4')));

  test('nobody else can edit, not even the admin', async () => {
    await assertFails(fixScore('priya', 'm3'));
    await assertFails(fixScore('alice', 'm3'));
    await assertFails(fixScore('bob', 'm3'));
  });

  test('an edit changes only the score', async () => {
    await assertFails(fixScore('dev', 'm3', { teamB: ['priya'] }));
    await assertFails(fixScore('dev', 'm3', { recordedBy: 'priya' }));
    await assertFails(fixScore('dev', 'm3', { createdAt: Timestamp.now() }));
    await assertFails(fixScore('dev', 'm3', { stakeId: 'st1' }));
  });

  test('an edited score must be valid', async () => {
    await assertFails(fixScore('dev', 'm3', { sets: [{ a: 21, b: 20 }] }));
    await assertFails(fixScore('dev', 'm3', { target: 10, sets: [{ a: 10, b: 5 }] }));
    await assertFails(fixScore('dev', 'm3', { sets: [] }));
  });

  test('the recorder can delete within 5 minutes', () =>
    assertSucceeds(deleteDoc(doc(as('dev'), 'groups/g1/matches/m3'))));

  test('the recorder cannot delete after 5 minutes', () =>
    assertFails(deleteDoc(doc(as('dev'), 'groups/g1/matches/m4'))));

  test('another member cannot delete a match', () =>
    assertFails(deleteDoc(doc(as('priya'), 'groups/g1/matches/m3'))));

  test('the admin can delete a match at any time', () =>
    assertSucceeds(deleteDoc(doc(as('alice'), 'groups/g1/matches/m4'))));

  test('a non-member cannot delete a match', () =>
    assertFails(deleteDoc(doc(as('bob'), 'groups/g1/matches/m3'))));

  test('a recorder who left the group cannot edit or delete', async () => {
    await env.withSecurityRulesDisabled((context) =>
      deleteDoc(doc(context.firestore(), 'groups/g1/members/dev')),
    );
    await assertFails(fixScore('dev', 'm3'));
    await assertFails(deleteDoc(doc(as('dev'), 'groups/g1/matches/m3')));
  });

  test('the admin can delete the group with its matches', () => {
    const db = as('alice');
    const batch = writeBatch(db);
    for (const mid of ['m1', 'm3', 'm4']) batch.delete(doc(db, `groups/g1/matches/${mid}`));
    batch.delete(doc(db, 'groups/g1/sessions/s0'));
    batch.delete(doc(db, 'groups/g1/sessions/s1'));
    for (const [uid] of players) batch.delete(doc(db, `groups/g1/members/${uid}`));
    batch.delete(doc(db, 'invites/ABCDEF'));
    batch.delete(doc(db, 'groups/g1'));
    return assertSucceeds(batch.commit());
  });
});
