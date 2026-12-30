import { api } from '../api.js';
import { attempt } from '../attempt.js';
import { CONVERSION_KEY_CODE, EXACT_TYPING, FIELDS } from '../constants.js';
import { button, element, labelled } from '../dom.js';
import { showNotice } from '../notice.js';
import { refreshList } from '../store.js';
import { TEXTS } from '../texts.js';
import { withClosingMarks } from '../words.js';
import { wordEditor } from './wordEditor.js';

function noticeText({ word, isNew, gainedSentence }) {
  if (isNew) return TEXTS.ADDED;
  return (word.isLearned ? TEXTS.KNOWN_LEARNED : TEXTS.KNOWN) + (gainedSentence ? TEXTS.WITH_SENTENCE : '');
}

const isOwn = (name, found, word, saved) =>
  word[name] !== '' && word[name] !== found[name] && word[name] !== saved[name];

async function add(found, word) {
  const reply = await api.add(word);
  const own = [FIELDS.MEANING, FIELDS.SENTENCE].filter((name) => isOwn(name, found, word, reply.word));
  if (reply.isNew || own.length === 0) return noticeText(reply);
  if (!window.confirm(TEXTS.CONFIRM_CHANGE(own.map((name) => word[name])))) return noticeText(reply);
  const edit = Object.fromEntries(own.map((name) => [name, word[name]]));
  if (FIELDS.MEANING in edit) edit.meaningSource = word.meaningSource;
  await api.change(reply.word.id, edit);
  return TEXTS.KNOWN_CHANGED;
}

export function lookupView() {
  let lastRequest = 0;
  const choice = element('div');
  const draft = element('div');
  const field = element('textarea', {
    rows: 3,
    placeholder: TEXTS.TEXT_PLACEHOLDER,
    enterKeyHint: 'search',
    spellcheck: false,
    attributes: EXACT_TYPING,
    onkeydown: submitOnEnter,
    onpaste: () => setTimeout(() => form.requestSubmit()),
  });
  const form = element(
    'form',
    { onsubmit: lookUp },
    labelled(TEXTS.TEXT, field),
    element(
      'div',
      { className: 'actions' },
      element('button', { className: 'primary' }, TEXTS.LOOK_UP),
      button(TEXTS.CLEAR, clear, 'clear'),
    ),
  );

  function submitOnEnter(event) {
    const isConverting = event.isComposing || event.keyCode === CONVERSION_KEY_CODE;
    if (event.key !== 'Enter' || event.shiftKey || isConverting) return;
    event.preventDefault();
    form.requestSubmit();
  }

  function clear() {
    lastRequest += 1;
    field.value = '';
    choice.replaceChildren();
    draft.replaceChildren();
    field.focus();
  }

  async function latest(request) {
    lastRequest += 1;
    const number = lastRequest;
    const reply = await attempt(request);
    return number === lastRequest ? reply : undefined;
  }

  async function lookUp(event) {
    event.preventDefault();
    const text = field.value;
    if (text.trim() === '') return;
    const reply = await latest(() => api.lookUp(text));
    if (!reply) return;
    choice.replaceChildren(...(reply.choice ? pieces(reply.choice) : []));
    draft.replaceChildren();
    if (reply.card) showDraft(reply.card, () => {
      if (field.value !== text) return;
      field.value = '';
      field.focus();
    });
  }

  function pieces({ text, pieces: all }) {
    const nodes = withClosingMarks(all).map((piece) =>
      piece.isWord ? element('span', { className: 'unbroken' }, pieceButton(text, piece), piece.marks) : piece.text,
    );
    return [element('h2', {}, TEXTS.CHOOSE), element('p', { className: 'choice' }, ...nodes)];
  }

  function pieceButton(text, piece) {
    const node = button(piece.text, async () => {
      const card = await latest(() => api.lookUpWord(text, piece));
      if (!card) return;
      choice.querySelector('[aria-pressed]')?.removeAttribute('aria-pressed');
      node.setAttribute('aria-pressed', 'true');
      showDraft(card, () => node.classList.add('saved'));
    });
    return node;
  }

  function showDraft(card, onSaved) {
    const editor = wordEditor(card, (word, edit) => api.card({ ...word, ...edit }));
    const save = button(TEXTS.SAVE, async () => {
      save.disabled = true;
      const notice = await attempt(async () => add(card.word, await editor.savedWord()));
      save.disabled = false;
      if (!notice) return;
      showNotice(notice);
      if (draft.contains(editor.root)) draft.replaceChildren();
      onSaved();
      refreshList();
    }, 'primary');
    draft.replaceChildren(editor.root, element('div', { className: 'save-bar' }, save));
    draft.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
  }

  return [form, choice, draft];
}
