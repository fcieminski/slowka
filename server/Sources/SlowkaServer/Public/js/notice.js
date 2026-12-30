import { LIMITS } from './constants.js';

const notice = document.getElementById('notice');
let timer;

export function hideNotice() {
  clearTimeout(timer);
  notice.textContent = '';
}

function show(text, milliseconds) {
  clearTimeout(timer);
  notice.textContent = text;
  timer = setTimeout(hideNotice, milliseconds);
}

export const showNotice = (text) => show(text, LIMITS.NOTICE_MILLISECONDS);

export const showFailure = (text) => show(text, LIMITS.FAILURE_MILLISECONDS);
