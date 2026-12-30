import { api } from '../api.js';
import { succeeds } from '../attempt.js';
import { ROUTES } from '../constants.js';
import { dayAndTime } from '../dates.js';
import { button, element, link } from '../dom.js';
import { refreshList } from '../store.js';
import { TEXTS } from '../texts.js';
import { wordEditor } from './wordEditor.js';

async function change({ id }, edit) {
  const changed = await api.change(id, edit);
  refreshList();
  return changed;
}

async function leaveAfter(action) {
  if (!(await succeeds(action))) return;
  location.hash = ROUTES.HOME;
  refreshList();
}

export function wordView(card) {
  const { word } = card;
  const editor = wordEditor(card, change);

  const toggleLearned = () =>
    leaveAfter(async () => {
      await editor.savedWord();
      await api.setLearned(word.id, !word.isLearned);
    });

  function remove() {
    if (!window.confirm(TEXTS.CONFIRM_DELETE(word.headword))) return;
    leaveAfter(async () => {
      await api.remove(word.id);
      editor.discardTyped();
    });
  }

  const nodes = [
    element(
      'div',
      { className: 'toolbar' },
      link(TEXTS.BACK, ROUTES.HOME),
      button(word.isLearned ? TEXTS.RELEARN : TEXTS.LEARNED, toggleLearned),
    ),
    editor.root,
    element(
      'p',
      { className: 'hint' },
      `${TEXTS.ADDED_ON(dayAndTime(word.createdAt))} · `,
      button(TEXTS.DELETE, remove, 'plain'),
    ),
  ];
  return { nodes, save: editor.savedWord, refresh: () => editor.refresh(({ id }) => api.word(id)) };
}
