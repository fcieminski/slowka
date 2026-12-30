import { ROUTES } from '../constants.js';
import { element, externalLink, link } from '../dom.js';
import { TEXTS } from '../texts.js';

const sourceItem = (source) =>
  element(
    'section',
    {},
    element('h2', {}, source.name),
    element('p', {}, TEXTS.SOURCE_NOTE(source)),
    element(
      'p',
      { className: 'links' },
      externalLink(TEXTS.SOURCE_PAGE, source.url),
      externalLink(TEXTS.LICENSE_TEXT, source.licenseURL),
    ),
  );

export const sourcesView = (sources) => [
  element('div', { className: 'toolbar' }, link(TEXTS.BACK, ROUTES.HOME)),
  element('h1', { tabIndex: -1 }, TEXTS.SOURCES),
  ...sources.map(sourceItem),
];
