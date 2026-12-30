import { api } from '../api.js';
import { attempt, succeeds } from '../attempt.js';
import { EVENTS, PRIVACY_PAGE } from '../constants.js';
import { button, element, labelled, link } from '../dom.js';
import { emailField, labelledNewPassword, newPasswordField, passwordField } from '../fields.js';
import { hideNotice } from '../notice.js';
import { TEXTS } from '../texts.js';

const hint = (...nodes) => element('p', { className: 'hint' }, ...nodes);

const announceSignIn = () => window.dispatchEvent(new Event(EVENTS.SIGNED_IN));

function form({ action, whenDone, label }, ...nodes) {
  async function submit(event) {
    event.preventDefault();
    hideNotice();
    const send = event.target.querySelector('button.primary');
    send.disabled = true;
    if (await succeeds(action)) whenDone();
    send.disabled = false;
  }
  return element(
    'form',
    { onsubmit: submit },
    element('h1', {}, TEXTS.APP),
    ...nodes,
    element('button', { className: 'primary' }, label),
  );
}

export function signInView() {
  const root = element('div', { className: 'sign-in' });
  const help = element('div', { className: 'help' });
  const email = emailField();

  const backToSignIn = () => element('p', {}, button(TEXTS.BACK_TO_SIGN_IN, showSignIn, 'plain'));
  const haveCode = () => button(TEXTS.HAVE_CODE, () => showNewPassword(), 'plain');

  function showSignIn() {
    const password = passwordField();
    root.replaceChildren(
      form(
        { action: () => api.signIn(email.value, password.value), whenDone: announceSignIn, label: TEXTS.SIGN_IN },
        labelled(TEXTS.EMAIL, email),
        labelled(TEXTS.PASSWORD, password),
      ),
      help,
    );
  }

  function showCodeRequest(sentText) {
    let address;
    const request = form(
      {
        action: () => {
          address = email.value;
          return api.sendCode(address);
        },
        whenDone: () => {
          if (request.isConnected) showNewPassword(hint(sentText(address)));
        },
        label: TEXTS.SEND_CODE,
      },
      labelled(TEXTS.EMAIL, email),
      hint(TEXTS.SEND_CODE_HINT),
    );
    root.replaceChildren(request, element('p', {}, haveCode()), backToSignIn());
  }

  function showNewPassword(...explanation) {
    const code = element('input', {
      name: 'code',
      className: 'code',
      placeholder: TEXTS.CODE_PLACEHOLDER,
      autocomplete: 'one-time-code',
      autocapitalize: 'characters',
      spellcheck: false,
      required: true,
    });
    const password = newPasswordField();
    root.replaceChildren(
      form(
        {
          action: () => api.setPassword(email.value, code.value, password.value),
          whenDone: announceSignIn,
          label: TEXTS.SET_PASSWORD,
        },
        ...explanation,
        labelled(TEXTS.EMAIL, email),
        labelled(TEXTS.CODE, code),
        labelledNewPassword(password),
      ),
      backToSignIn(),
    );
  }

  function helpWithMail(isRegistrationOpen) {
    if (isRegistrationOpen) {
      return [hint(button(TEXTS.NEW_ACCOUNT_OR_PASSWORD, () => showCodeRequest(TEXTS.CODE_SENT), 'plain'))];
    }
    return [
      hint(button(TEXTS.FORGOTTEN_PASSWORD, () => showCodeRequest(TEXTS.CODE_SENT_TO_MEMBER), 'plain')),
      hint(haveCode(), element('br'), TEXTS.ONLY_INVITED),
    ];
  }

  async function showHelp() {
    const site = await attempt(api.site);
    help.replaceChildren(
      ...(site?.sendsCodes
        ? helpWithMail(site.isRegistrationOpen)
        : [hint(haveCode(), element('br'), TEXTS.HAVE_CODE_HINT)]),
      hint(link(TEXTS.PRIVACY, PRIVACY_PAGE)),
    );
  }

  showSignIn();
  showHelp();
  return root;
}
