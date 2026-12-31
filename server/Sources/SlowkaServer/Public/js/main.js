import { api } from './api.js';
import { attempt, succeeds } from './attempt.js';
import { EVENTS, ROUTES, VIEWS } from './constants.js';
import { button, element } from './dom.js';
import { showFailure } from './notice.js';
import { refreshList } from './store.js';
import { TEXTS } from './texts.js';
import { listView } from './views/list.js';
import { lookupView } from './views/lookup.js';
import { accountView } from './views/account.js';
import { dictionariesView, loadDictionaries } from './views/dictionaries.js';
import { signInView } from './views/signIn.js';
import { wordView } from './views/word.js';

const list = document.getElementById('list');
const content = document.getElementById('content');
const lookup = lookupView();
const doNothing = async () => {};
const PAGES = {
  [ROUTES.DICTIONARIES]: {
    view: VIEWS.DICTIONARIES,
    title: TEXTS.DICTIONARIES,
    load: loadDictionaries,
    nodes: dictionariesView,
  },
  [ROUTES.ACCOUNT]: { view: VIEWS.ACCOUNT, title: TEXTS.ACCOUNT, load: api.account, nodes: accountView },
};
let isSignedIn = false;
let shownAddress;
let saveShown = doNothing;
let refreshShown = doNothing;

function show(view, title, nodes, { save = doNothing, refresh = doNothing } = {}) {
  document.title = title;
  document.body.dataset.view = view;
  list.hidden = view === VIEWS.START;
  shownAddress = view === VIEWS.START ? undefined : location.hash;
  saveShown = save;
  refreshShown = refresh;
  content.replaceChildren(...nodes);
  window.scrollTo(0, 0);
  content.querySelector('h1[tabindex]')?.focus({ preventScroll: true });
}

const canLeave = async () =>
  (await succeeds(saveShown)) || !isSignedIn || window.confirm(TEXTS.CONFIRM_LEAVING);

const stayWhereWeWere = () => location.replace(shownAddress || ROUTES.HOME);

async function openWord(address) {
  const card = await attempt(() => api.word(address.slice(ROUTES.WORD.length)));
  if (location.hash !== address || address === shownAddress || !isSignedIn) return;
  if (!card) {
    stayWhereWeWere();
    return;
  }
  const { nodes, ...actions } = wordView(card);
  show(VIEWS.WORD, card.word.headword, nodes, actions);
}

async function openLoaded(address) {
  const { view, title, load, nodes } = PAGES[address];
  const loaded = await attempt(load);
  if (location.hash !== address || !isSignedIn) return;
  if (loaded) show(view, title, nodes(loaded, () => openLoaded(address)));
  else stayWhereWeWere();
}

async function openPage() {
  const address = location.hash;
  if (!isSignedIn || address === shownAddress) return;
  const isLeaving = await canLeave();
  if (!isSignedIn || location.hash !== address) return;
  if (!isLeaving) location.hash = shownAddress;
  else if (address.startsWith(ROUTES.WORD)) await openWord(address);
  else if (PAGES[address]) await openLoaded(address);
  else show(VIEWS.HOME, TEXTS.APP, lookup);
}

const showStart = (...nodes) => show(VIEWS.START, TEXTS.APP, nodes);

function showSignIn() {
  if (isSignedIn) showFailure(TEXTS.SIGNED_OUT);
  isSignedIn = false;
  showStart(signInView());
}

async function start() {
  showStart();
  isSignedIn = await refreshList();
  if (isSignedIn) await openPage();
  else if (content.childElementCount === 0) {
    showStart(element('p', {}, TEXTS.NOT_LOADED), button(TEXTS.RETRY, start));
  }
}

async function signOut() {
  if ((await canLeave()) && (await succeeds(api.signOut))) location.reload();
}

async function refreshWhenVisible() {
  if (document.hidden || !isSignedIn) return;
  if (await refreshList()) await succeeds(refreshShown);
}

list.append(...listView({ signOut }));
window.addEventListener('hashchange', openPage);
window.addEventListener(EVENTS.SIGNED_IN, start);
window.addEventListener(EVENTS.SIGNED_OUT, showSignIn);
window.addEventListener('focus', refreshWhenVisible);
document.addEventListener('visibilitychange', refreshWhenVisible);
start();
