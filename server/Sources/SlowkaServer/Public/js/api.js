import { API, HTTP } from './constants.js';
import { TEXTS } from './texts.js';

export class ApiError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

async function send(method, path, body) {
  const options = { method };
  if (body) {
    options.body = JSON.stringify(body);
    options.headers = { 'Content-Type': 'application/json' };
  }
  let response;
  try {
    response = await fetch(path, options);
  } catch {
    throw new ApiError(0, TEXTS.OFFLINE);
  }
  if (response.status === HTTP.NO_CONTENT) return null;
  if (response.ok) {
    return response.json().catch(() => {
      throw new ApiError(0, TEXTS.OFFLINE);
    });
  }
  const reply = await response.json().catch(() => null);
  throw new ApiError(response.status, reply?.error?.message ?? TEXTS.FAILED);
}

const wordPath = (id) => `${API.WORDS}/${encodeURIComponent(id)}`;

export const api = {
  site: () => send('GET', API.SITE),
  sendCode: (email) => send('POST', API.CODE, { email }),
  signIn: (email, password) => send('POST', API.SESSION, { email, password }),
  setPassword: (email, code, password) => send('PUT', API.PASSWORD, { email, code, password }),
  signOut: () => send('DELETE', API.SESSION),
  account: () => send('GET', API.ACCOUNT),
  changePassword: (password, newPassword) => send('PUT', API.ACCOUNT_PASSWORD, { password, newPassword }),
  addDictionary: (language) => send('PUT', `${API.LANGUAGES}/${language}`),
  removeDictionary: (language) => send('DELETE', `${API.LANGUAGES}/${language}`),
  signOutDevice: (id) => send('DELETE', `${API.DEVICES}/${encodeURIComponent(id)}`),
  deleteAccount: (password) => send('POST', API.ACCOUNT_DELETION, { password }),
  sources: () => send('GET', API.SOURCES),
  words: () => send('GET', API.WORDS),
  word: (id) => send('GET', wordPath(id)),
  add: (word) => send('POST', API.WORDS, word),
  change: (id, edit) => send('PATCH', wordPath(id), edit),
  setLearned: (id, isLearned) => send('PUT', `${wordPath(id)}/learned`, { isLearned }),
  remove: (id) => send('DELETE', wordPath(id)),
  lookUp: (text) => send('POST', API.LOOKUP, { text }),
  card: (word) => send('POST', API.LOOKUP_CARD, word),
  lookUpWord: (text, piece) => send('POST', API.LOOKUP_WORD, { text, start: piece.start, length: piece.length }),
};
