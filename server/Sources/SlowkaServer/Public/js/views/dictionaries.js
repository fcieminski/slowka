import { api } from '../api.js';
import { succeeds } from '../attempt.js';
import { LOCALE, ROUTES } from '../constants.js';
import { button, element, externalLink, hint, link, section } from '../dom.js';
import { TEXTS } from '../texts.js';
import { languageName } from '../words.js';

const sourceItem = (source) =>
  section(
    source.name,
    element('p', {}, TEXTS.SOURCE_NOTE(source)),
    element(
      'p',
      { className: 'links' },
      externalLink(TEXTS.SOURCE_PAGE, source.url),
      externalLink(TEXTS.LICENSE_TEXT, source.licenseURL),
    ),
  );

function chosenDictionaries({ languages, dictionaries }, reopen) {
  async function change(request) {
    if (await succeeds(request)) await reopen();
  }

  const row = (code) =>
    element(
      'li',
      {},
      element('span', {}, languageName(code)),
      languages.length === 1
        ? null
        : button(TEXTS.REMOVE_DICTIONARY, () => change(() => api.removeDictionary(code)), 'plain'),
    );
  const others = dictionaries
    .filter((code) => !languages.includes(code))
    .map((code) => ({ code, name: languageName(code) }))
    .sort((first, second) => first.name.localeCompare(second.name, LOCALE));
  const picker = element(
    'select',
    { required: true, attributes: { 'aria-label': TEXTS.ADD_DICTIONARY } },
    element('option', { value: '' }, TEXTS.ADD_DICTIONARY),
    ...others.map(({ code, name }) => element('option', { value: code }, name)),
  );
  const add = (event) => {
    event.preventDefault();
    return change(() => api.addDictionary(picker.value));
  };
  return section(
    TEXTS.CHOSEN_DICTIONARIES,
    element('ul', { className: 'items' }, ...languages.map(row)),
    element('form', { onsubmit: add }, element('div', { className: 'actions' }, picker, element('button', {}, TEXTS.ADD))),
    hint(TEXTS.DICTIONARIES_HINT),
  );
}

export const loadDictionaries = async () => ({ account: await api.account(), sources: await api.sources() });

export const dictionariesView = ({ account, sources }, reopen) => [
  element('div', { className: 'toolbar' }, link(TEXTS.BACK, ROUTES.HOME)),
  element('h1', { tabIndex: -1 }, TEXTS.DICTIONARIES),
  chosenDictionaries(account, reopen),
  element('details', {}, element('summary', {}, TEXTS.SOURCES), ...sources.map(sourceItem)),
];
