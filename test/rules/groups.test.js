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
  collectionGroup,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  query,
  serverTimestamp,
  setDoc,
  updateDoc,
  where,
  writeBatch,
} from 'firebase/firestore';

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-courtiq-groups',
    firestore: { rules: readFileSync('../../firestore.rules', 'utf8') },
  });
});

after(() => env.cleanup());

// Alice is the admin of g1 (code ABCDEF) and Dev is a member. Bob is in no
// group. Carol never saved a name.
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    const now = Timestamp.now();
    await setDoc(doc(db, 'users/alice'), { name: 'Alice' });
    await setDoc(doc(db, 'users/bob'), { name: 'Bob' });
    await setDoc(doc(db, 'users/dev'), { name: 'Dev' });
    await setDoc(doc(db, 'groups/g1'), {
      name: 'Smashers',
      adminId: 'alice',
      inviteCode: 'ABCDEF',
      createdAt: now,
    });
    await setDoc(doc(db, 'groups/g1/members/alice'), {
      uid: 'alice',
      name: 'Alice',
      groupName: 'Smashers',
      joinedAt: now,
      code: 'ABCDEF',
    });
    await setDoc(doc(db, 'groups/g1/members/dev'), {
      uid: 'dev',
      name: 'Dev',
      groupName: 'Smashers',
      joinedAt: now,
      code: 'ABCDEF',
    });
    await setDoc(doc(db, 'invites/ABCDEF'), {
      groupId: 'g1',
      groupName: 'Smashers',
    });
  });
});

const as = (uid) => env.authenticatedContext(uid).firestore();
const signedOut = () => env.unauthenticatedContext().firestore();

const member = (uid, overrides = {}) => ({
  uid,
  name: 'Bob',
  groupName: 'Smashers',
  joinedAt: serverTimestamp(),
  code: 'ABCDEF',
  ...overrides,
});

// The batch the app sends to create a group; parts can be changed or left out.
function createGroup(db, uid, { group = {}, code = 'QWERTY', invite = true } = {}) {
  const batch = writeBatch(db);
  batch.set(doc(db, 'groups/g2'), {
    name: 'Night Owls',
    adminId: uid,
    inviteCode: code,
    createdAt: serverTimestamp(),
    ...group,
  });
  batch.set(
    doc(db, `groups/g2/members/${uid}`),
    member(uid, { groupName: group.name ?? 'Night Owls', code }),
  );
  if (invite) {
    batch.set(doc(db, `invites/${code}`), {
      groupId: 'g2',
      groupName: group.name ?? 'Night Owls',
    });
  }
  return batch.commit();
}

describe('groups/{gid}', () => {
  test('a user can create a group with its member and invite', () =>
    assertSucceeds(createGroup(as('bob'), 'bob')));

  test('a member can read their group', () =>
    assertSucceeds(getDoc(doc(as('alice'), 'groups/g1'))));

  test('a non-member cannot read the group', () =>
    assertFails(getDoc(doc(as('bob'), 'groups/g1'))));

  test('a signed-out user cannot create a group', () =>
    assertFails(createGroup(signedOut(), 'bob')));

  test('a group cannot be created without its invite', () =>
    assertFails(createGroup(as('bob'), 'bob', { invite: false })));

  test("a group cannot take another group's code", () =>
    assertFails(createGroup(as('bob'), 'bob', { code: 'ABCDEF' })));

  test('a group cannot name someone else as admin', () =>
    assertFails(createGroup(as('bob'), 'bob', { group: { adminId: 'alice' } })));

  test('a group cannot use a code with I or O', () =>
    assertFails(createGroup(as('bob'), 'bob', { code: 'QWERTI' })));

  test('a group cannot have an empty name', () =>
    assertFails(createGroup(as('bob'), 'bob', { group: { name: '' } })));

  test('a group cannot set its own creation time', () =>
    assertFails(
      createGroup(as('bob'), 'bob', { group: { createdAt: Timestamp.now() } }),
    ));

  test('a group cannot have extra fields', () =>
    assertFails(createGroup(as('bob'), 'bob', { group: { premium: true } })));

  test('a new group cannot start with an open session', () =>
    assertFails(createGroup(as('bob'), 'bob', { group: { openSessionId: 's1' } })));

  test('a group can be created with no open session', () =>
    assertSucceeds(createGroup(as('bob'), 'bob', { group: { openSessionId: null } })));

  test('the admin cannot rename the group', () =>
    assertFails(updateDoc(doc(as('alice'), 'groups/g1'), { name: 'X' })));
});

describe('invites/{code}', () => {
  test('a signed-in user can read an invite', () =>
    assertSucceeds(getDoc(doc(as('bob'), 'invites/ABCDEF'))));

  test('a signed-out user cannot read an invite', () =>
    assertFails(getDoc(doc(signedOut(), 'invites/ABCDEF'))));

  test('nobody can list the invites', () =>
    assertFails(getDocs(collection(as('bob'), 'invites'))));

  test('an admin cannot add a second invite to an existing group', () =>
    assertFails(
      setDoc(doc(as('alice'), 'invites/ZZZZZZ'), {
        groupId: 'g1',
        groupName: 'Smashers',
      }),
    ));

  test('nobody can change or delete an invite', async () => {
    await assertFails(
      updateDoc(doc(as('alice'), 'invites/ABCDEF'), { groupId: 'g9' }),
    );
    await assertFails(deleteDoc(doc(as('alice'), 'invites/ABCDEF')));
  });
});

describe('groups/{gid}/members/{uid}', () => {
  test('a user can join with the right code', () =>
    assertSucceeds(setDoc(doc(as('bob'), 'groups/g1/members/bob'), member('bob'))));

  test('a user cannot join with a wrong code', () =>
    assertFails(
      setDoc(doc(as('bob'), 'groups/g1/members/bob'), member('bob', { code: 'QWERTY' })),
    ));

  test('a user cannot add someone else', () =>
    assertFails(
      setDoc(doc(as('bob'), 'groups/g1/members/carol'), member('carol')),
    ));

  test("a member cannot use someone else's name", () =>
    assertFails(
      setDoc(doc(as('bob'), 'groups/g1/members/bob'), member('bob', { name: 'Alice' })),
    ));

  test('a user with no saved name joins as Unknown', () =>
    assertSucceeds(
      setDoc(
        doc(as('carol'), 'groups/g1/members/carol'),
        member('carol', { name: 'Unknown' }),
      ),
    ));

  test('a member doc must carry the real group name', () =>
    assertFails(
      setDoc(
        doc(as('bob'), 'groups/g1/members/bob'),
        member('bob', { groupName: 'Fake' }),
      ),
    ));

  test('a member cannot set their own join time', () =>
    assertFails(
      setDoc(
        doc(as('bob'), 'groups/g1/members/bob'),
        member('bob', { joinedAt: Timestamp.now() }),
      ),
    ));

  test('a member doc cannot have extra fields', () =>
    assertFails(
      setDoc(doc(as('bob'), 'groups/g1/members/bob'), member('bob', { admin: true })),
    ));

  test('a member can list the players', () =>
    assertSucceeds(getDocs(collection(as('alice'), 'groups/g1/members'))));

  test('a non-member cannot list the players', () =>
    assertFails(getDocs(collection(as('bob'), 'groups/g1/members'))));

  test('a non-member cannot read a player', () =>
    assertFails(getDoc(doc(as('bob'), 'groups/g1/members/alice'))));

  test('a user can check their own member doc before joining', () =>
    assertSucceeds(getDoc(doc(as('bob'), 'groups/g1/members/bob'))));

  test('My groups can query your own member docs', () =>
    assertSucceeds(
      getDocs(query(collectionGroup(as('alice'), 'members'), where('uid', '==', 'alice'))),
    ));

  test("My groups cannot query someone else's member docs", () =>
    assertFails(
      getDocs(query(collectionGroup(as('bob'), 'members'), where('uid', '==', 'alice'))),
    ));

  test('nobody can query every member doc', () =>
    assertFails(getDocs(collectionGroup(as('alice'), 'members'))));
});

describe('renaming a member', () => {
  // Alice saves her new name first, as the app does.
  async function saveName(name) {
    await env.withSecurityRulesDisabled((context) =>
      setDoc(doc(context.firestore(), 'users/alice'), { name }),
    );
  }

  test('a member can change their name to their saved name', async () => {
    await saveName('Alice Lee');
    await assertSucceeds(
      updateDoc(doc(as('alice'), 'groups/g1/members/alice'), { name: 'Alice Lee' }),
    );
  });

  test('a member cannot use a name other than their saved name', () =>
    assertFails(
      updateDoc(doc(as('alice'), 'groups/g1/members/alice'), { name: 'Queen' }),
    ));

  test("a member cannot rename someone else", () =>
    assertFails(
      updateDoc(doc(as('alice'), 'groups/g1/members/dev'), { name: 'Alice' }),
    ));

  test('a rename cannot change other fields', async () => {
    await saveName('Alice Lee');
    await assertFails(
      updateDoc(doc(as('alice'), 'groups/g1/members/alice'), {
        name: 'Alice Lee',
        groupName: 'Fake',
      }),
    );
  });

  test('a name cannot be longer than 30 characters', async () => {
    await saveName('A'.repeat(31));
    await assertFails(
      updateDoc(doc(as('alice'), 'groups/g1/members/alice'), { name: 'A'.repeat(31) }),
    );
  });

  test('a name cannot be empty', async () => {
    await saveName('');
    await assertFails(
      updateDoc(doc(as('alice'), 'groups/g1/members/alice'), { name: '' }),
    );
  });
});

// Deletes g1, every member doc and the invite in one batch, as the app does.
function deleteGroup(db, uids) {
  const batch = writeBatch(db);
  for (const uid of uids) batch.delete(doc(db, `groups/g1/members/${uid}`));
  batch.delete(doc(db, 'invites/ABCDEF'));
  batch.delete(doc(db, 'groups/g1'));
  return batch.commit();
}

describe('hand off, leave, remove and delete', () => {
  test('the admin can make a member admin', () =>
    assertSucceeds(updateDoc(doc(as('alice'), 'groups/g1'), { adminId: 'dev' })));

  test('the admin cannot make a non-member admin', () =>
    assertFails(updateDoc(doc(as('alice'), 'groups/g1'), { adminId: 'bob' })));

  test('a member cannot make themselves admin', () =>
    assertFails(updateDoc(doc(as('dev'), 'groups/g1'), { adminId: 'dev' })));

  test('the admin can leave by handing off in the same batch', () => {
    const db = as('alice');
    const batch = writeBatch(db);
    batch.update(doc(db, 'groups/g1'), { adminId: 'dev' });
    batch.delete(doc(db, 'groups/g1/members/alice'));
    return assertSucceeds(batch.commit());
  });

  test('the admin cannot leave without handing off', () =>
    assertFails(deleteDoc(doc(as('alice'), 'groups/g1/members/alice'))));

  test('a member can leave', () =>
    assertSucceeds(deleteDoc(doc(as('dev'), 'groups/g1/members/dev'))));

  test('the admin can remove a member', () =>
    assertSucceeds(deleteDoc(doc(as('alice'), 'groups/g1/members/dev'))));

  test('a member cannot remove someone else', () =>
    assertFails(deleteDoc(doc(as('dev'), 'groups/g1/members/alice'))));

  test('a non-member cannot remove a player', () =>
    assertFails(deleteDoc(doc(as('bob'), 'groups/g1/members/dev'))));

  test('the admin can delete the group with its members and invite', () =>
    assertSucceeds(deleteGroup(as('alice'), ['alice', 'dev'])));

  test('a member cannot delete the group', () =>
    assertFails(deleteGroup(as('dev'), ['alice', 'dev'])));

  test('the group cannot be deleted while its invite stays', () => {
    const db = as('alice');
    const batch = writeBatch(db);
    batch.delete(doc(db, 'groups/g1/members/alice'));
    batch.delete(doc(db, 'groups/g1/members/dev'));
    batch.delete(doc(db, 'groups/g1'));
    return assertFails(batch.commit());
  });

  test('the admin can delete a group of 15 players in one batch', async () => {
    const others = Array.from({ length: 13 }, (_, i) => `p${i}`);
    await env.withSecurityRulesDisabled(async (context) => {
      for (const uid of others) {
        await setDoc(doc(context.firestore(), `groups/g1/members/${uid}`), {
          uid,
          name: uid,
          groupName: 'Smashers',
          joinedAt: Timestamp.now(),
          code: 'ABCDEF',
        });
      }
    });
    await assertSucceeds(deleteGroup(as('alice'), ['alice', 'dev', ...others]));
  });
});
