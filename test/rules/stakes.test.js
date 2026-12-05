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
  getDocs,
  serverTimestamp,
  setDoc,
  updateDoc,
  writeBatch,
} from 'firebase/firestore';

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-courtiq-stakes',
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

// Alice (admin), Dev, Priya and Sam are in g1, checked in to the open session
// s1; s0 has ended. Dev added these stakes on Alice vs Dev: k1 was played in
// m1, which Alice won; kd in m0, a draw; k2 is not played yet; k0 is from the
// ended session. Bob is in no group.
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
    const stakes = {
      k1: { matchId: 'm1' },
      kd: { matchId: 'm0' },
      k2: {},
      k0: { sessionId: 's0' },
    };
    for (const [id, overrides] of Object.entries(stakes)) {
      await setDoc(doc(db, `groups/g1/stakes/${id}`), {
        ...stake('dev', overrides),
        createdAt: now,
      });
    }
    await setDoc(doc(db, 'groups/g1/matches/m1'), {
      ...singles({ stakeId: 'k1' }),
      createdAt: now,
    });
    await setDoc(doc(db, 'groups/g1/matches/m0'), {
      ...singles({ stakeId: 'kd', sets: [{ a: 21, b: 15 }, { a: 15, b: 21 }] }),
      createdAt: now,
    });
  });
});

const as = (uid) => env.authenticatedContext(uid).firestore();
const newStake = (uid) => doc(as(uid), 'groups/g1/stakes/k9');
const stakeDoc = (uid, id = 'k1') => doc(as(uid), `groups/g1/stakes/${id}`);

function stake(uid, overrides = {}) {
  return {
    sessionId: 's1',
    item: '1 protein bar',
    teamA: ['alice'],
    teamB: ['dev'],
    acceptedBy: ['alice', 'dev'],
    createdBy: uid,
    createdAt: serverTimestamp(),
    paid: false,
    matchId: null,
    ...overrides,
  };
}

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

const doubles = {
  teamA: ['alice', 'dev'],
  teamB: ['priya', 'sam'],
  acceptedBy: ['alice', 'dev', 'priya', 'sam'],
};

describe('adding a stake', () => {
  test('a player can add a stake everyone agreed to', () =>
    assertSucceeds(setDoc(newStake('alice'), stake('alice'))));

  test('a doubles stake lists all four players', () =>
    assertSucceeds(setDoc(newStake('priya'), stake('priya', doubles))));

  test('a member who is not playing cannot add a stake', () =>
    assertFails(setDoc(newStake('sam'), stake('sam'))));

  test('a non-member cannot add a stake', () =>
    assertFails(setDoc(newStake('bob'), stake('bob'))));

  test('a stake cannot be added as someone else', () =>
    assertFails(setDoc(newStake('alice'), stake('dev'))));

  test('everyone in the match must be in acceptedBy, and nobody else', async () => {
    await assertFails(setDoc(newStake('alice'), stake('alice', { acceptedBy: ['alice'] })));
    await assertFails(
      setDoc(newStake('alice'), stake('alice', { acceptedBy: ['alice', 'sam'] })),
    );
  });

  test('a new stake cannot be paid or tied to a match', async () => {
    await assertFails(setDoc(newStake('alice'), stake('alice', { paid: true })));
    await assertFails(setDoc(newStake('alice'), stake('alice', { matchId: 'm1' })));
  });

  test('a stake cannot set its own time', () =>
    assertFails(
      setDoc(newStake('alice'), stake('alice', { createdAt: Timestamp.now() })),
    ));

  test('a stake goes only into the open session', async () => {
    await assertFails(setDoc(newStake('alice'), stake('alice', { sessionId: 's0' })));
    await assertFails(setDoc(newStake('alice'), stake('alice', { sessionId: 'nope' })));
  });

  test('the item is 1 to 40 characters with no spaces around it', async () => {
    await assertFails(setDoc(newStake('alice'), stake('alice', { item: '' })));
    await assertFails(setDoc(newStake('alice'), stake('alice', { item: 'x'.repeat(41) })));
    await assertFails(setDoc(newStake('alice'), stake('alice', { item: ' bar ' })));
  });

  test('teams are the same size, 1 or 2, with nobody on both', async () => {
    await assertFails(
      setDoc(
        newStake('alice'),
        stake('alice', { teamB: ['dev', 'sam'], acceptedBy: ['alice', 'dev', 'sam'] }),
      ),
    );
    await assertFails(
      setDoc(newStake('alice'), stake('alice', { teamB: ['alice'], acceptedBy: ['alice', 'alice'] })),
    );
  });

  test('every player must be checked in to the session', async () => {
    await env.withSecurityRulesDisabled((context) =>
      updateDoc(doc(context.firestore(), 'groups/g1/sessions/s1'), {
        checkedIn: ['alice'],
      }),
    );
    await assertFails(setDoc(newStake('alice'), stake('alice')));
  });

  test('every player must be a member', () =>
    assertFails(
      setDoc(newStake('alice'), stake('alice', { teamB: ['bob'], acceptedBy: ['alice', 'bob'] })),
    ));

  test('no extra fields', () =>
    assertFails(setDoc(newStake('alice'), stake('alice', { amount: 5 }))));
});

describe('reading stakes', () => {
  test('a member can list stakes', () =>
    assertSucceeds(getDocs(collection(as('sam'), 'groups/g1/stakes'))));

  test('a non-member cannot list stakes', () =>
    assertFails(getDocs(collection(as('bob'), 'groups/g1/stakes'))));
});

// Saves match m2 for stake [stakeId] and points the stake at it, in one
// batch, as the app does; [link] false leaves the stake out.
function playFor(uid, stakeId, overrides = {}, link = true) {
  const db = as(uid);
  const batch = writeBatch(db);
  batch.set(
    doc(db, 'groups/g1/matches/m2'),
    singles({ stakeId, recordedBy: uid, ...overrides }),
  );
  if (link) batch.update(doc(db, `groups/g1/stakes/${stakeId}`), { matchId: 'm2' });
  return batch.commit();
}

describe('playing for a stake', () => {
  test('a match can be played for a stake on the same teams', () =>
    assertSucceeds(playFor('sam', 'k2')));

  test('the stake must point at the match in the same batch', () =>
    assertFails(playFor('alice', 'k2', {}, false)));

  test('a second match cannot use a stake that already has one', () =>
    assertFails(playFor('dev', 'k1', { teamA: ['dev'], teamB: ['alice'] })));

  test('a match cannot use a stake on other teams', () =>
    assertFails(
      playFor('alice', 'k2', {
        teamA: ['priya'],
        teamB: ['sam'],
        names: { priya: 'Priya', sam: 'Sam' },
      }),
    ));

  test('a match cannot use a stake from another session', () =>
    assertFails(playFor('alice', 'k0')));

  test('a stake cannot be pointed at a match on its own', () =>
    assertFails(updateDoc(stakeDoc('alice', 'k2'), { matchId: 'm1' })));
});

describe('marking a stake paid', () => {
  test('a winner can mark the stake paid', () =>
    assertSucceeds(updateDoc(stakeDoc('alice'), { paid: true })));

  test('a loser cannot mark their own stake paid', () =>
    assertFails(updateDoc(stakeDoc('dev'), { paid: true })));

  test('a member who did not play cannot mark it paid', () =>
    assertFails(updateDoc(stakeDoc('sam'), { paid: true })));

  test('nobody can mark a drawn match paid', async () => {
    await assertFails(updateDoc(stakeDoc('alice', 'kd'), { paid: true }));
    await assertFails(updateDoc(stakeDoc('dev', 'kd'), { paid: true }));
  });

  test('a stake not played yet cannot be paid', () =>
    assertFails(updateDoc(stakeDoc('alice', 'k2'), { paid: true })));

  test('marking paid cannot change the match or anything else', async () => {
    await assertFails(updateDoc(stakeDoc('alice'), { paid: true, matchId: 'm0' }));
    await assertFails(updateDoc(stakeDoc('alice'), { paid: true, item: '2 bars' }));
    await assertFails(updateDoc(stakeDoc('alice'), { acceptedBy: ['alice'] }));
  });

  test('a paid stake cannot be paid again', async () => {
    await updateDoc(stakeDoc('alice'), { paid: true });
    await assertFails(updateDoc(stakeDoc('alice'), { paid: true }));
  });
});

describe('removing a stake', () => {
  test('the player who added it can remove it before it is played', () =>
    assertSucceeds(deleteDoc(stakeDoc('dev', 'k2'))));

  test('nobody can remove it once its match is played', () =>
    assertFails(deleteDoc(stakeDoc('dev', 'k1'))));

  test('another player cannot remove it', () =>
    assertFails(deleteDoc(stakeDoc('alice', 'k2'))));

  test('nobody can remove it after the session ended', () =>
    assertFails(deleteDoc(stakeDoc('dev', 'k0'))));

  test('the admin can delete the group with its stakes', () => {
    const db = as('alice');
    const batch = writeBatch(db);
    for (const [uid] of players) batch.delete(doc(db, `groups/g1/members/${uid}`));
    for (const id of ['s0', 's1']) batch.delete(doc(db, `groups/g1/sessions/${id}`));
    for (const id of ['m0', 'm1']) batch.delete(doc(db, `groups/g1/matches/${id}`));
    for (const id of ['k0', 'k1', 'k2', 'kd']) batch.delete(doc(db, `groups/g1/stakes/${id}`));
    batch.delete(doc(db, 'invites/ABCDEF'));
    batch.delete(doc(db, 'groups/g1'));
    return assertSucceeds(batch.commit());
  });

  test('the admin cannot delete a stake on its own', () =>
    assertFails(deleteDoc(stakeDoc('alice', 'k0'))));
});
