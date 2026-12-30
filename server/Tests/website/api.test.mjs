import assert from 'node:assert/strict';
import { test } from 'node:test';

import { api } from '../../Sources/SlowkaServer/Public/js/api.js';
import { TEXTS } from '../../Sources/SlowkaServer/Public/js/texts.js';

const answerWith = (answer) => {
  globalThis.fetch = answer;
};

test('a connection that breaks in the middle of an answer is reported like a missing one', async () => {
  answerWith(async () => new Response('[{"headword":'));
  await assert.rejects(api.words(), { status: 0, message: TEXTS.OFFLINE });
  answerWith(async () => {
    throw new TypeError('Failed to fetch');
  });
  await assert.rejects(api.words(), { status: 0, message: TEXTS.OFFLINE });
});

test('a refusal carries the message of the server', async () => {
  answerWith(async () => Response.json({ error: { message: 'Złe hasło.' } }, { status: 403 }));
  await assert.rejects(api.words(), { status: 403, message: 'Złe hasło.' });
});
