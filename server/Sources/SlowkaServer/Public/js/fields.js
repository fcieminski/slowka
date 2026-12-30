import { EXACT_TYPING, LIMITS, PASSWORDS } from './constants.js';
import { element, labelled } from './dom.js';
import { TEXTS } from './texts.js';

export const emailField = (value = '') =>
  element('input', {
    type: 'email',
    name: 'email',
    autocomplete: 'username',
    required: true,
    value,
    attributes: EXACT_TYPING,
  });

export const passwordField = () =>
  element('input', { type: 'password', name: 'password', autocomplete: PASSWORDS.CURRENT, required: true });

export const newPasswordField = () =>
  element('input', {
    type: 'password',
    name: 'new-password',
    autocomplete: PASSWORDS.NEW,
    minLength: LIMITS.MIN_PASSWORD_LENGTH,
    required: true,
  });

export function labelledNewPassword(field) {
  const toggle = element('input', {
    type: 'checkbox',
    onchange: () => {
      field.type = toggle.checked ? 'text' : 'password';
    },
  });
  return element(
    'div',
    { className: 'new-password' },
    labelled(TEXTS.NEW_PASSWORD, field),
    element('p', { className: 'hint' }, TEXTS.NEW_PASSWORD_HINT),
    element('label', { className: 'check' }, toggle, TEXTS.SHOW_PASSWORD),
  );
}
