import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  Timestamp,
  arrayRemove,
  arrayUnion,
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
    projectId: 'demo-courtiq-sessions',
    firestore: { rules: readFileSync('../../firestore.rules', 'utf8') },
  });
});

after(() => env.cleanup());

// Alice (admin) and Dev are in g1, with session s1 open and Alice checked
// in. Bob is in no group.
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
    for (const [uid, name] of [['alice', 'Alice'], ['dev', 'Dev']]) {
      await setDoc(doc(db, `groups/g1/members/${uid}`), {
        uid,
        name,
        groupName: 'Smashers',
        joinedAt: now,
        code: 'ABCDEF',
      });
    }
    await setDoc(doc(db, 'invites/ABCDEF'), { groupId: 'g1', groupName: 'Smashers' });
    await setDoc(doc(db, 'groups/g1/sessions/s1'), {
      startedBy: 'alice',
      startedAt: now,
      endedAt: null,
      open: true,
      checkedIn: ['alice'],
      onBreak: [],
    });
  });
});

const as = (uid) => env.authenticatedContext(uid).firestore();
const s1 = (uid) => doc(as(uid), 'groups/g1/sessions/s1');

const newSession = (uid, overrides = {}) => ({
  startedBy: uid,
  startedAt: serverTimestamp(),
  endedAt: null,
  open: true,
  checkedIn: [uid],
  onBreak: [],
  ...overrides,
});

describe('groups/{gid}/sessions/{sid}', () => {
  test('a member can start a session', () =>
    assertSucceeds(setDoc(doc(as('dev'), 'groups/g1/sessions/s2'), newSession('dev'))));

  test('a non-member cannot start a session', () =>
    assertFails(setDoc(doc(as('bob'), 'groups/g1/sessions/s2'), newSession('bob'))));

  test('a session cannot be started for someone else', () =>
    assertFails(
      setDoc(
        doc(as('dev'), 'groups/g1/sessions/s2'),
        newSession('dev', { startedBy: 'alice' }),
      ),
    ));

  test('a session cannot set its own start time', () =>
    assertFails(
      setDoc(
        doc(as('dev'), 'groups/g1/sessions/s2'),
        newSession('dev', { startedAt: Timestamp.now() }),
      ),
    ));

  test('a new session checks in only the starter', () =>
    assertFails(
      setDoc(
        doc(as('dev'), 'groups/g1/sessions/s2'),
        newSession('dev', { checkedIn: ['dev', 'alice'] }),
      ),
    ));

  test('a new session must be open', () =>
    assertFails(
      setDoc(doc(as('dev'), 'groups/g1/sessions/s2'), newSession('dev', { open: false })),
    ));

  test('a member can read and list sessions', async () => {
    await assertSucceeds(getDoc(s1('dev')));
    await assertSucceeds(getDocs(collection(as('dev'), 'groups/g1/sessions')));
  });

  test('a non-member cannot read or list sessions', async () => {
    await assertFails(getDoc(s1('bob')));
    await assertFails(getDocs(collection(as('bob'), 'groups/g1/sessions')));
  });

  test('a member can check in a friend', () =>
    assertSucceeds(updateDoc(s1('alice'), { checkedIn: arrayUnion('dev') })));

  test('a non-member cannot be checked in', () =>
    assertFails(updateDoc(s1('alice'), { checkedIn: arrayUnion('bob') })));

  test('only one player can be checked in at a time', () =>
    assertFails(updateDoc(s1('dev'), { checkedIn: ['alice', 'dev', 'dev2'] })));

  test('a player cannot be listed twice', () =>
    assertFails(updateDoc(s1('alice'), { checkedIn: ['alice', 'alice'] })));

  test('a non-member cannot change the session', () =>
    assertFails(updateDoc(s1('bob'), { checkedIn: arrayUnion('bob') })));

  test('a checked-in player can take a break', () =>
    assertSucceeds(updateDoc(s1('alice'), { onBreak: arrayUnion('alice') })));

  test('a player who is not checked in cannot be on a break', () =>
    assertFails(updateDoc(s1('dev'), { onBreak: arrayUnion('dev') })));

  test('a member can check out a friend', () =>
    assertSucceeds(
      updateDoc(s1('dev'), {
        checkedIn: arrayRemove('alice'),
        onBreak: arrayRemove('alice'),
      }),
    ));

  test('a member can end the session', () =>
    assertSucceeds(updateDoc(s1('dev'), { open: false, endedAt: serverTimestamp() })));

  test('ending cannot set its own time', () =>
    assertFails(updateDoc(s1('dev'), { open: false, endedAt: Timestamp.now() })));

  test('nobody can change who started the session', () =>
    assertFails(updateDoc(s1('dev'), { startedBy: 'dev' })));

  test('an ended session cannot be reopened or changed', async () => {
    await env.withSecurityRulesDisabled((context) =>
      updateDoc(doc(context.firestore(), 'groups/g1/sessions/s1'), {
        open: false,
        endedAt: Timestamp.now(),
      }),
    );
    await assertFails(updateDoc(s1('alice'), { open: true, endedAt: null }));
    await assertFails(updateDoc(s1('alice'), { checkedIn: arrayUnion('dev') }));
  });

  test('a session cannot be deleted on its own', () =>
    assertFails(deleteDoc(s1('alice'))));

  test('the admin can delete the group with its sessions', () => {
    const db = as('alice');
    const batch = writeBatch(db);
    batch.delete(doc(db, 'groups/g1/sessions/s1'));
    batch.delete(doc(db, 'groups/g1/members/alice'));
    batch.delete(doc(db, 'groups/g1/members/dev'));
    batch.delete(doc(db, 'invites/ABCDEF'));
    batch.delete(doc(db, 'groups/g1'));
    return assertSucceeds(batch.commit());
  });
});
