import { LANGUAGE_NAMES_UNKNOWN_TO_CHROME, LEARNED_TAB, LOCALE } from './constants.js';

const HIRAGANA_OFFSET = 0x60;
const CLOSING_MARKS = /^[\p{Pe}\p{Pf}\p{Po}]+/u;
const LANGUAGE_NAMES = new Intl.DisplayNames(LOCALE, { type: 'language' });

const toHiragana = (text) =>
  text.replace(/[ァ-ヶ]/g, (kana) => String.fromCharCode(kana.charCodeAt(0) - HIRAGANA_OFFSET));

const normalized = (text) =>
  toHiragana(text.normalize('NFKC'))
    .toLowerCase()
    .replaceAll('ł', 'l')
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .normalize('NFC');

export function languageName(code) {
  const name = LANGUAGE_NAMES_UNKNOWN_TO_CHROME[code] ?? LANGUAGE_NAMES.of(code);
  return name[0].toUpperCase() + name.slice(1);
}

export const isInTab = (word, tab) => (tab === LEARNED_TAB ? word.isLearned : !word.isLearned && word.language === tab);

export function tabsOf(words) {
  const languages = [...new Set(words.filter((word) => !word.isLearned).map((word) => word.language))].sort(
    (first, second) => languageName(first).localeCompare(languageName(second), LOCALE),
  );
  return words.some((word) => word.isLearned) ? [...languages, LEARNED_TAB] : languages;
}

export function found(words, query) {
  const wanted = normalized(query.trim());
  return words.filter((word) =>
    [word.headword, word.reading, word.surface, word.meaning].some((text) => normalized(text).includes(wanted)),
  );
}

const closingMarks = (piece) => (piece && !piece.isWord ? (piece.text.match(CLOSING_MARKS)?.[0] ?? '') : '');

export const withClosingMarks = (pieces) =>
  pieces.map((piece, index) => {
    if (piece.isWord) return { ...piece, marks: closingMarks(pieces[index + 1]) };
    return pieces[index - 1]?.isWord ? { ...piece, text: piece.text.slice(closingMarks(piece).length) } : piece;
  });

export const shortMeaning = (word) => word.meaning.replaceAll('\n', '; ');
