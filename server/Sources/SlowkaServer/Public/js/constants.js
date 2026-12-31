export const API = {
  SITE: '/api/site',
  CODE: '/api/code',
  SESSION: '/api/session',
  PASSWORD: '/api/password',
  ACCOUNT: '/api/account',
  ACCOUNT_PASSWORD: '/api/account/password',
  ACCOUNT_DELETION: '/api/account/deletion',
  DEVICES: '/api/account/devices',
  LANGUAGES: '/api/account/languages',
  WORDS_FILE: '/api/account/words.csv',
  WORDS: '/api/words',
  LOOKUP: '/api/lookup',
  LOOKUP_WORD: '/api/lookup/word',
  LOOKUP_CARD: '/api/lookup/card',
  SOURCES: '/api/sources',
};

export const HTTP = {
  NO_CONTENT: 204,
  UNAUTHORIZED: 401,
};

export const ROUTES = {
  HOME: '#/',
  WORD: '#/word/',
  DICTIONARIES: '#/dictionaries',
  ACCOUNT: '#/account',
};

export const PRIVACY_PAGE = '/privacy.html';

export const PASSWORDS = {
  CURRENT: 'current-password',
  NEW: 'new-password',
};

export const LANGUAGES = {
  JAPANESE: 'ja',
};

export const LANGUAGE_NAMES_UNKNOWN_TO_CHROME = {
  ba: 'baszkirski',
  bo: 'tybetański',
  ce: 'czeczeński',
  cu: 'cerkiewnosłowiański',
  gv: 'manx',
  io: 'ido',
  kl: 'grenlandzki',
  kw: 'kornijski',
  nv: 'nawaho',
  pi: 'palijski',
  vo: 'wolapik',
};

export const MEANING_SOURCES = {
  NONE: 'none',
  DICTIONARY: 'dictionary',
  USER: 'user',
};

export const FIELDS = {
  HEADWORD: 'headword',
  READING: 'reading',
  MEANING: 'meaning',
  SENTENCE: 'sentence',
};

export const FORMS = {
  MEANING: [FIELDS.MEANING],
  SENTENCE: [FIELDS.SENTENCE],
  SPELLING: [FIELDS.HEADWORD, FIELDS.READING],
};

export const EXACT_TYPING = { autocapitalize: 'none', autocorrect: 'off' };

export const ENTRY_FIELDS = ['language', 'headword', 'reading', 'partOfSpeech', 'meaning', 'meaningSource', 'spokenForm'];

export const CONVERSION_KEY_CODE = 229;

export const SPOKEN_FORMS = {
  READING: 'reading',
};

export const VIEWS = {
  START: 'start',
  HOME: 'home',
  WORD: 'word',
  DICTIONARIES: 'dictionaries',
  ACCOUNT: 'account',
};

export const EVENTS = {
  WORDS_CHANGED: 'words-changed',
  SIGNED_IN: 'signed-in',
  SIGNED_OUT: 'signed-out',
};

export const LEARNED_TAB = 'learned';

export const LIMITS = {
  NOTICE_MILLISECONDS: 4000,
  FAILURE_MILLISECONDS: 10000,
  SAVE_DELAY_MILLISECONDS: 400,
  MIN_TEXT_ROWS: 2,
  MIN_PASSWORD_LENGTH: 10,
};

export const LOCALE = 'pl-PL';
