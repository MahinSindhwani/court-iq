import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  setDoc,
} from 'firebase/firestore';

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-courtiq-users',
    firestore: { rules: readFileSync('../../firestore.rules', 'utf8') },
  });
});

after(() => env.cleanup());

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled((context) =>
    setDoc(doc(context.firestore(), 'users/bob'), { name: 'Bob' }),
  );
});

const as = (uid) => env.authenticatedContext(uid).firestore();
const signedOut = () => env.unauthenticatedContext().firestore();

describe('users/{uid}', () => {
  test('a signed-in user can read another user', () =>
    assertSucceeds(getDoc(doc(as('alice'), 'users/bob'))));

  test('a signed-out user cannot read a user', () =>
    assertFails(getDoc(doc(signedOut(), 'users/bob'))));

  test('nobody can list all users', () =>
    assertFails(getDocs(collection(as('alice'), 'users'))));

  test('a user can create their own doc with a name', () =>
    assertSucceeds(setDoc(doc(as('alice'), 'users/alice'), { name: 'Alice' })));

  test('a user can change their own name', () =>
    assertSucceeds(setDoc(doc(as('bob'), 'users/bob'), { name: 'Bobby' })));

  test('a signed-out user cannot create a user', () =>
    assertFails(setDoc(doc(signedOut(), 'users/alice'), { name: 'Alice' })));

  test("a user cannot write someone else's doc", () =>
    assertFails(setDoc(doc(as('alice'), 'users/bob'), { name: 'Hacked' })));

  test('a user cannot add other fields', () =>
    assertFails(
      setDoc(doc(as('alice'), 'users/alice'), { name: 'Alice', admin: true }),
    ));

  test('a user cannot save an empty name', () =>
    assertFails(setDoc(doc(as('alice'), 'users/alice'), { name: '' })));

  test('a user cannot save a name with spaces around it', () =>
    assertFails(setDoc(doc(as('alice'), 'users/alice'), { name: ' Alice ' })));

  test('a user cannot save a 31-character name', () =>
    assertFails(
      setDoc(doc(as('alice'), 'users/alice'), { name: 'a'.repeat(31) }),
    ));

  test('a user cannot save a name that is not a string', () =>
    assertFails(setDoc(doc(as('alice'), 'users/alice'), { name: 42 })));

  test('a user cannot remove their name', () =>
    assertFails(setDoc(doc(as('bob'), 'users/bob'), {})));

  test('a user cannot delete their doc', () =>
    assertFails(deleteDoc(doc(as('bob'), 'users/bob'))));
});
