// Sesión 9 · Reto 1 — pruebas automatizadas de las reglas de Firestore.
//
// Se ejecutan contra el emulador local (nunca contra producción). Comprueban
// lectura propia, lectura ajena y validación de datos sobre la misma colección
// que usa la app: users/{uid}/transactions/{txId}.
//
// Ejecutar desde test/rules/:
//   npm install
//   firebase emulators:exec --only firestore --project demo-wallet "npm test"
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, resolve } from 'node:path';
import { after, before, beforeEach, test } from 'node:test';
import {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} from '@firebase/rules-unit-testing';
import {
  doc,
  getDoc,
  setDoc,
  Timestamp,
  setLogLevel,
} from 'firebase/firestore';

const here = dirname(fileURLToPath(import.meta.url));
const rulesPath = resolve(here, '..', '..', 'firestore.rules');

// Un movimiento válido tal como lo escribe la app: autoría fijada por el cliente
// con su propio uid y los tipos/rangos que exige validTransaction().
function validTransaction(uid) {
  return {
    title: 'Sueldo de prácticas',
    category: 'Trabajo',
    amount: 1200,
    type: 'income',
    date: Timestamp.fromDate(new Date('2026-12-01T10:00:00Z')),
    createdBy: uid,
  };
}

let testEnv;

before(async () => {
  // Silencia los avisos esperados de permiso denegado durante assertFails.
  setLogLevel('error');
  testEnv = await initializeTestEnvironment({
    projectId: 'demo-wallet',
    firestore: {
      rules: readFileSync(rulesPath, 'utf8'),
      host: '127.0.0.1',
      port: 8080,
    },
  });
});

after(async () => {
  await testEnv.cleanup();
});

beforeEach(async () => {
  await testEnv.clearFirestore();
});

test('un usuario autenticado lee su propio movimiento', async () => {
  // Semilla escrita sin reglas, para preparar el estado.
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(
      doc(context.firestore(), 'users/alice/transactions/t1'),
      validTransaction('alice'),
    );
  });

  const alice = testEnv.authenticatedContext('alice');
  await assertSucceeds(
    getDoc(doc(alice.firestore(), 'users/alice/transactions/t1')),
  );
});

test('un usuario no puede leer el movimiento de otro', async () => {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(
      doc(context.firestore(), 'users/alice/transactions/t1'),
      validTransaction('alice'),
    );
  });

  const mallory = testEnv.authenticatedContext('mallory');
  await assertFails(
    getDoc(doc(mallory.firestore(), 'users/alice/transactions/t1')),
  );
});

test('un usuario sin sesión no puede leer', async () => {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(
      doc(context.firestore(), 'users/alice/transactions/t1'),
      validTransaction('alice'),
    );
  });

  const anon = testEnv.unauthenticatedContext();
  await assertFails(
    getDoc(doc(anon.firestore(), 'users/alice/transactions/t1')),
  );
});

test('el dueño crea un movimiento válido', async () => {
  const alice = testEnv.authenticatedContext('alice');
  await assertSucceeds(
    setDoc(
      doc(alice.firestore(), 'users/alice/transactions/t2'),
      validTransaction('alice'),
    ),
  );
});

test('rechaza un monto no positivo', async () => {
  const alice = testEnv.authenticatedContext('alice');
  await assertFails(
    setDoc(doc(alice.firestore(), 'users/alice/transactions/t3'), {
      ...validTransaction('alice'),
      amount: 0,
    }),
  );
});

test('rechaza un tipo fuera del catálogo', async () => {
  const alice = testEnv.authenticatedContext('alice');
  await assertFails(
    setDoc(doc(alice.firestore(), 'users/alice/transactions/t4'), {
      ...validTransaction('alice'),
      type: 'transfer',
    }),
  );
});

test('rechaza un autor falsificado', async () => {
  const alice = testEnv.authenticatedContext('alice');
  await assertFails(
    setDoc(
      doc(alice.firestore(), 'users/alice/transactions/t5'),
      validTransaction('mallory'),
    ),
  );
});
