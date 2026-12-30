import { api } from '../api.js';
import { succeeds } from '../attempt.js';
import { API, PRIVACY_PAGE, ROUTES } from '../constants.js';
import { dayText } from '../dates.js';
import { button, element, labelled, link } from '../dom.js';
import { emailField, labelledNewPassword, newPasswordField, passwordField } from '../fields.js';
import { showNotice } from '../notice.js';
import { TEXTS } from '../texts.js';

const section = (title, ...nodes) => element('section', {}, element('h2', {}, title), ...nodes);

const hint = (text) => element('p', { className: 'hint' }, text);

function deviceRow(device) {
  async function signOut() {
    if (!window.confirm(TEXTS.CONFIRM_DEVICE(device.name))) return;
    if (!(await succeeds(() => api.signOutDevice(device.id)))) return;
    row.remove();
    showNotice(TEXTS.DEVICE_SIGNED_OUT);
  }

  const row = element(
    'li',
    {},
    element('span', {}, device.name),
    element(
      'span',
      { className: 'hint' },
      device.isCurrent ? TEXTS.THIS_DEVICE : TEXTS.LAST_USED(dayText(device.lastUsedAt)),
    ),
    device.isCurrent ? null : button(TEXTS.SIGN_OUT, signOut, 'plain'),
  );
  return row;
}

function hiddenEmail(email) {
  const field = emailField(email);
  field.hidden = true;
  return field;
}

function changePasswordForm(account, reopen) {
  const password = passwordField();
  const newPassword = newPasswordField();

  async function change(event) {
    event.preventDefault();
    if (!(await succeeds(() => api.changePassword(password.value, newPassword.value)))) return;
    await reopen();
    showNotice(TEXTS.PASSWORD_CHANGED);
  }

  return element(
    'form',
    { onsubmit: change },
    hiddenEmail(account.email),
    labelled(TEXTS.CURRENT_PASSWORD, password),
    labelledNewPassword(newPassword),
    hint(TEXTS.CHANGE_PASSWORD_HINT),
    element('button', {}, TEXTS.CHANGE_PASSWORD),
  );
}

function deleteAccountForm(account) {
  const password = passwordField();

  async function remove(event) {
    event.preventDefault();
    if (!window.confirm(TEXTS.CONFIRM_ACCOUNT)) return;
    if (await succeeds(() => api.deleteAccount(password.value))) location.reload();
  }

  return element(
    'form',
    { onsubmit: remove },
    hint(TEXTS.DELETE_ACCOUNT_HINT),
    hiddenEmail(account.email),
    labelled(TEXTS.PASSWORD, password),
    element('button', {}, TEXTS.DELETE_ACCOUNT),
  );
}

const folded = (title, form) => element('details', {}, element('summary', {}, title), form);

export const accountView = (account, reopen) => [
  element('div', { className: 'toolbar' }, link(TEXTS.BACK, ROUTES.HOME)),
  element('h1', { tabIndex: -1 }, TEXTS.ACCOUNT),
  element('p', {}, account.email),
  section(TEXTS.DEVICES, element('ul', { className: 'devices' }, ...account.devices.map(deviceRow))),
  section(
    TEXTS.MY_WORDS,
    element('p', {}, element('a', { href: API.WORDS_FILE, download: '' }, TEXTS.DOWNLOAD)),
    hint(TEXTS.DOWNLOAD_HINT),
  ),
  folded(TEXTS.CHANGE_PASSWORD, changePasswordForm(account, reopen)),
  folded(TEXTS.DELETE_ACCOUNT, deleteAccountForm(account)),
  element('p', {}, link(TEXTS.PRIVACY, PRIVACY_PAGE)),
];
