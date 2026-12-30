import assert from 'node:assert/strict';
import { test } from 'node:test';

import { found, isInTab, languageName, tabsOf, withClosingMarks } from '../../Sources/SlowkaServer/Public/js/words.js';

const word = (headword, reading, meaning, language = 'ja', isLearned = false) => ({
  headword,
  reading,
  surface: headword,
  meaning,
  language,
  isLearned,
});

const WORDS = [
  word('借りる', 'かりる', 'pożyczać'),
  word('学校', 'がっこう', 'szkoła'),
  word('コーヒー', '', 'kawa'),
  word('borrow', '', 'pożyczać', 'en'),
  word('dog', '', 'pies', 'en', true),
];

const headwords = (query) => found(WORDS, query).map((item) => item.headword);

test('search ignores Polish marks, letter case and the kind of kana', () => {
  assert.deepEqual(headwords('POZYCZAC'), ['借りる', 'borrow']);
  assert.deepEqual(headwords('szkola'), ['学校']);
  assert.deepEqual(headwords('カリ'), ['借りる']);
  assert.deepEqual(headwords('こーひー'), ['コーヒー']);
});

test('search tells か from が', () => {
  assert.deepEqual(headwords('かっこう'), []);
  assert.deepEqual(headwords('がっこう'), ['学校']);
});

test('learned words have their own tab at the end', () => {
  assert.deepEqual(tabsOf(WORDS), ['en', 'ja', 'learned']);
  assert.deepEqual(tabsOf([]), []);
  assert.deepEqual(WORDS.filter((item) => isInTab(item, 'learned')).map((item) => item.headword), ['dog']);
  assert.deepEqual(WORDS.filter((item) => isInTab(item, 'en')).map((item) => item.headword), ['borrow']);
});

test('language names are Polish', () => {
  assert.equal(languageName('ja'), 'Japoński');
});

test('a closing mark stays with the word before it', () => {
  const pieces = [['「', false], ['本', true], ['」と', false], ['言う', true], ['。', false], ['そう', true]];
  const joined = withClosingMarks(pieces.map(([text, isWord]) => ({ text, isWord })));
  assert.deepEqual(joined.map((piece) => piece.text + (piece.marks ?? '')), ['「', '本」', 'と', '言う。', '', 'そう']);
});
