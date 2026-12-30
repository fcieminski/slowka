import { LOCALE } from './constants.js';
import { TEXTS } from './texts.js';

const DAY = new Intl.DateTimeFormat(LOCALE, { day: 'numeric', month: 'long', year: 'numeric' });
const TIME = new Intl.DateTimeFormat(LOCALE, { hour: '2-digit', minute: '2-digit' });

function yesterday() {
  const date = new Date();
  date.setDate(date.getDate() - 1);
  return date;
}

export function dayText(iso) {
  const day = DAY.format(new Date(iso));
  if (day === DAY.format(new Date())) return TEXTS.TODAY;
  return day === DAY.format(yesterday()) ? TEXTS.YESTERDAY : day;
}

export const dayAndTime = (iso) => `${dayText(iso).toLowerCase()}, ${TIME.format(new Date(iso))}`;
