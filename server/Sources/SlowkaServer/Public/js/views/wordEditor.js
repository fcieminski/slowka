import { attempt, succeeds } from '../attempt.js';
import { ENTRY_FIELDS, EXACT_TYPING, FIELDS, FORMS, LANGUAGES, LIMITS, MEANING_SOURCES } from '../constants.js';
import { button, element, labelled } from '../dom.js';
import { rubyText, sentenceText } from '../ruby.js';
import { speak } from '../speech.js';
import { TEXTS } from '../texts.js';
import { languageName, shortMeaning } from '../words.js';

const caption = (word) =>
  [word.partOfSpeech, word.surface === word.headword ? '' : TEXTS.IN_TEXT(word.surface)].filter(Boolean).join(' · ');

const entryChange = (entry) => Object.fromEntries(ENTRY_FIELDS.map((name) => [name, entry[name]]));

export function wordEditor(firstCard, change) {
  let card = firstCard;
  let lastRequest = Promise.resolve();
  let meaningTimer;
  const openForms = new Set();
  const root = element('article', { className: 'word' });
  const fields = {
    [FIELDS.MEANING]: element('textarea', {
      placeholder: TEXTS.MEANING_PLACEHOLDER,
      autocapitalize: 'none',
      oninput: saveMeaningSoon,
    }),
    [FIELDS.SENTENCE]: element('textarea', {
      placeholder: TEXTS.SENTENCE_PLACEHOLDER,
      rows: LIMITS.MIN_TEXT_ROWS,
      attributes: { 'aria-label': TEXTS.SENTENCE },
    }),
    [FIELDS.HEADWORD]: element('input', { required: true, attributes: EXACT_TYPING }),
    [FIELDS.READING]: element('input', { attributes: EXACT_TYPING }),
  };

  const isUnsaved = (name) => fields[name].value !== fields[name].defaultValue;

  function typed(names) {
    const edit = {};
    for (const name of names.filter(isUnsaved)) {
      const text = fields[name].value.trim();
      if (text !== card.word[name]) edit[name] = text;
    }
    if (FIELDS.MEANING in edit) {
      edit.meaningSource = edit[FIELDS.MEANING] ? MEANING_SOURCES.USER : MEANING_SOURCES.NONE;
    }
    return edit;
  }

  async function send(names, chosen) {
    const edit = { ...typed(names), ...chosen };
    const sent = Object.keys(fields)
      .filter((name) => names.includes(name) || name in chosen)
      .map((name) => [name, fields[name].value]);
    if (Object.keys(edit).length > 0) card = await change(card.word, edit);
    for (const [name, text] of sent) fields[name].defaultValue = text;
  }

  function inTurn(request) {
    const running = lastRequest.then(request);
    lastRequest = running.catch(() => {});
    return running;
  }

  const save = (names, chosen = {}) => inTurn(() => send(names, chosen));

  async function reload(load) {
    const fresh = await load(card.word);
    if (JSON.stringify(fresh) === JSON.stringify(card)) return;
    card = fresh;
    render();
  }

  function saveMeaningSoon() {
    clearTimeout(meaningTimer);
    meaningTimer = setTimeout(() => attempt(() => save(FORMS.MEANING)), LIMITS.SAVE_DELAY_MILLISECONDS);
  }

  async function useEntry(entry) {
    if (await succeeds(() => save([], entryChange(entry)))) render();
  }

  async function finish(event, form) {
    event.preventDefault();
    if (!(await succeeds(() => save(form)))) return;
    if (!form.some(isUnsaved)) openForms.delete(form);
    render();
  }

  function header() {
    const { word } = card;
    return [
      element(
        'div',
        { className: 'title' },
        element('h1', { className: 'headword', lang: word.language, tabIndex: -1 }, ...rubyText(card.ruby)),
        button(TEXTS.LISTEN, () => speak(card.word)),
      ),
      element('p', { className: 'caption' }, caption(word)),
    ];
  }

  const entryNote = ({ language, partOfSpeech }) =>
    [language === card.word.language ? '' : languageName(language), partOfSpeech].filter(Boolean).join(' · ');

  function entryButton(entry) {
    const node = button('', () => useEntry(entry), 'entry');
    node.append(
      element('span', { className: 'headword', lang: entry.language }, entry.headword),
      element('span', { className: 'reading', lang: entry.language }, entry.reading),
      element('span', { className: 'entry-meaning' }, shortMeaning(entry)),
      element('span', { className: 'part-of-speech' }, entryNote(entry)),
    );
    return node;
  }

  function otherEntries() {
    if (card.otherEntries.length === 0) return null;
    const isFromDictionary = card.word.meaningSource === MEANING_SOURCES.DICTIONARY;
    return element(
      'section',
      {},
      element('h2', {}, isFromDictionary ? TEXTS.OTHER_ENTRIES : TEXTS.ENTRIES_TO_USE),
      ...card.otherEntries.map(entryButton),
    );
  }

  function sentence() {
    if (openForms.has(FORMS.SENTENCE)) {
      return element(
        'section',
        {},
        element('h2', {}, TEXTS.SENTENCE),
        element(
          'form',
          { onsubmit: (event) => finish(event, FORMS.SENTENCE) },
          fields[FIELDS.SENTENCE],
          element('button', {}, TEXTS.DONE),
        ),
      );
    }
    const startEditing = () => {
      openForms.add(FORMS.SENTENCE);
      render();
      fields[FIELDS.SENTENCE].focus();
    };
    return element(
      'section',
      {},
      element('h2', {}, TEXTS.SENTENCE, button(TEXTS.CHANGE, startEditing, 'plain')),
      element('p', { className: 'sentence', lang: card.word.language }, ...sentenceText(card.sentence)),
    );
  }

  function spelling() {
    const rememberState = ({ target }) => {
      if (target.open) openForms.add(FORMS.SPELLING);
      else openForms.delete(FORMS.SPELLING);
    };
    return element(
      'details',
      { open: openForms.has(FORMS.SPELLING), ontoggle: rememberState },
      element('summary', {}, TEXTS.SPELLING),
      element(
        'form',
        { onsubmit: (event) => finish(event, FORMS.SPELLING) },
        labelled(TEXTS.HEADWORD, fields[FIELDS.HEADWORD]),
        card.word.language === LANGUAGES.JAPANESE ? labelled(TEXTS.READING, fields[FIELDS.READING]) : null,
        element('button', {}, TEXTS.DONE),
      ),
    );
  }

  function showSavedTexts() {
    for (const name of [FIELDS.SENTENCE, FIELDS.HEADWORD, FIELDS.READING]) fields[name].lang = card.word.language;
    for (const [name, field] of Object.entries(fields)) {
      if (isUnsaved(name)) continue;
      field.defaultValue = card.word[name];
      field.value = card.word[name];
    }
    const lines = fields[FIELDS.MEANING].value.split('\n').length;
    fields[FIELDS.MEANING].rows = Math.max(LIMITS.MIN_TEXT_ROWS, lines);
  }

  function render() {
    const focused = document.activeElement;
    const hadFocus = root.contains(focused);
    showSavedTexts();
    const meaning = labelled(TEXTS.MEANING, fields[FIELDS.MEANING]);
    root.replaceChildren(...[...header(), meaning, otherEntries(), sentence(), spelling()].filter(Boolean));
    if (!hadFocus) return;
    focused.focus({ preventScroll: true });
    if (!root.contains(document.activeElement)) root.querySelector('h1').focus({ preventScroll: true });
  }

  render();
  return {
    root,
    refresh: (load) => inTurn(() => reload(load)),
    async savedWord() {
      clearTimeout(meaningTimer);
      for (const form of Object.values(FORMS)) await save(form);
      return card.word;
    },
    discardTyped() {
      clearTimeout(meaningTimer);
      for (const field of Object.values(fields)) field.defaultValue = field.value;
    },
  };
}
