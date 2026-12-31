import { EVENTS, LEARNED_TAB, ROUTES } from '../constants.js';
import { dayText } from '../dates.js';
import { button, element, link } from '../dom.js';
import { wordList } from '../store.js';
import { TEXTS } from '../texts.js';
import { found, isInTab, languageName, shortMeaning, tabsOf } from '../words.js';

const tabName = (tab) => (tab === LEARNED_TAB ? TEXTS.LEARNED : languageName(tab));

function wordRow(word) {
  const address = ROUTES.WORD + word.id;
  const row = link('', address, 'row');
  row.append(
    element(
      'span',
      { className: 'row-word' },
      element('span', { className: 'headword', lang: word.language }, word.headword),
      element('span', { className: 'reading', lang: word.language }, word.reading),
    ),
    element('span', { className: 'row-meaning' }, shortMeaning(word) || TEXTS.NO_MEANING),
  );
  return row;
}

function rowsByDay(words) {
  const days = words.map((word) => dayText(word.createdAt));
  return words.flatMap((word, index) =>
    days[index] === days[index - 1] ? [wordRow(word)] : [element('h2', {}, days[index]), wordRow(word)],
  );
}

export function listView({ signOut }) {
  let selected;
  const tabs = element('nav', { className: 'tabs' });
  const rows = element('div', { className: 'rows' });
  const search = element('input', {
    type: 'search',
    placeholder: TEXTS.SEARCH_PLACEHOLDER,
    oninput: render,
    attributes: { 'aria-label': TEXTS.SEARCH },
  });

  function tabButton(tab) {
    const count = wordList.words.filter((word) => isInTab(word, tab)).length;
    const tabNode = button(tabName(tab), () => {
      selected = tab;
      render();
      tabs.querySelector('[aria-pressed="true"]').focus();
    });
    tabNode.append(element('span', { className: 'count' }, String(count)));
    tabNode.setAttribute('aria-pressed', String(tab === selected));
    return tabNode;
  }

  function markOpened() {
    for (const row of rows.querySelectorAll('.row')) {
      row.setAttribute('aria-current', row.hash === location.hash ? 'page' : 'false');
    }
  }

  function render() {
    const available = tabsOf(wordList.words);
    if (!available.includes(selected)) [selected] = available;
    const isSearching = search.value.trim() !== '';
    const shown = isSearching
      ? found(wordList.words, search.value)
      : wordList.words.filter((word) => isInTab(word, selected));
    const emptyText = wordList.words.length === 0 ? TEXTS.EMPTY_LIST : TEXTS.NOTHING_FOUND;
    search.hidden = wordList.words.length === 0;
    tabs.hidden = isSearching;
    tabs.replaceChildren(...available.map(tabButton));
    rows.replaceChildren(...(shown.length ? rowsByDay(shown) : [element('p', { className: 'hint' }, emptyText)]));
    markOpened();
  }

  wordList.addEventListener(EVENTS.WORDS_CHANGED, render);
  window.addEventListener('hashchange', markOpened);
  render();
  return [
    search,
    tabs,
    rows,
    element(
      'footer',
      {},
      link(TEXTS.DICTIONARIES, ROUTES.DICTIONARIES),
      link(TEXTS.ACCOUNT, ROUTES.ACCOUNT),
      button(TEXTS.SIGN_OUT, signOut, 'plain'),
    ),
  ];
}
