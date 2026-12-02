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

// Alice (admin) and Dev are in g1, with session s1 open (the group points
// at it) and Alice checked in. Bob is in no group.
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
      openSessionId: 's1',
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

// Ends s1 without the rules, so a new session can be started.
const endS1 = () =>
  env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await updateDoc(doc(db, 'groups/g1/sessions/s1'), {
      open: false,
      endedAt: Timestamp.now(),
    });
    await updateDoc(doc(db, 'groups/g1'), { openSessionId: null });
  });

// The batch the app sends to start s2: the session and the group's pointer.
function start(uid, overrides = {}, { withPointer = true } = {}) {
  const db = as(uid);
  const batch = writeBatch(db);
  batch.set(doc(db, 'groups/g1/sessions/s2'), newSession(uid, overrides));
  if (withPointer) batch.update(doc(db, 'groups/g1'), { openSessionId: 's2' });
  return batch.commit();
}

// The batch the app sends to end s1: the session and the group's pointer.
function end(uid, { endedAt = serverTimestamp(), withPointer = true } = {}) {
  const db = as(uid);
  const batch = writeBatch(db);
  batch.update(doc(db, 'groups/g1/sessions/s1'), { open: false, endedAt });
  if (withPointer) batch.update(doc(db, 'groups/g1'), { openSessionId: null });
  return batch.commit();
}

describe('groups/{gid}/sessions/{sid}', () => {
  test('a member can start a session when none is open', async () => {
    await endS1();
    await assertSucceeds(start('dev'));
  });

  test('a session cannot be started while another is open', () =>
    assertFails(start('dev')));

  test("a session cannot be started without pointing the group at it", async () => {
    await endS1();
    await assertFails(start('dev', {}, { withPointer: false }));
  });

  test('the group cannot point at an old session', async () => {
    await endS1();
    await assertFails(updateDoc(doc(as('dev'), 'groups/g1'), { openSessionId: 's1' }));
  });

  test('a non-member cannot start a session', async () => {
    await endS1();
    await assertFails(start('bob'));
  });

  test('a session cannot be started for someone else', async () => {
    await endS1();
    await assertFails(start('dev', { startedBy: 'alice' }));
  });

  test('a session cannot set its own start time', async () => {
    await endS1();
    await assertFails(start('dev', { startedAt: Timestamp.now() }));
  });

  test('a new session checks in only the starter', async () => {
    await endS1();
    await assertFails(start('dev', { checkedIn: ['dev', 'alice'] }));
  });

  test('a new session must be open', async () => {
    await endS1();
    await assertFails(start('dev', { open: false }));
  });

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

  test('a member can end the session', () => assertSucceeds(end('dev')));

  test("ending must clear the group's open session", () =>
    assertFails(end('dev', { withPointer: false })));

  test("the group's open session cannot be cleared while it is still open", () =>
    assertFails(updateDoc(doc(as('dev'), 'groups/g1'), { openSessionId: null })));

  test('nothing but starting a session can set the open session', async () => {
    await endS1();
    await assertFails(updateDoc(doc(as('dev'), 'groups/g1'), { openSessionId: null }));
  });

  // A session opened before the group had a pointer, while the group points
  // at a newer one.
  test('an older open session can still be ended on its own', async () => {
    await env.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();
      await setDoc(doc(db, 'groups/g1/sessions/s2'), newSession('dev', { startedAt: Timestamp.now() }));
      await updateDoc(doc(db, 'groups/g1'), { openSessionId: 's2' });
    });
    await assertSucceeds(end('dev', { withPointer: false }));
  });

  test('ending cannot set its own time', () =>
    assertFails(end('dev', { endedAt: Timestamp.now() })));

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
