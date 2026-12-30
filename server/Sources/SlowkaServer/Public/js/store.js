import { api } from './api.js';
import { succeeds } from './attempt.js';
import { EVENTS } from './constants.js';

class WordList extends EventTarget {
  words = [];

  async refresh() {
    this.words = await api.words();
    this.dispatchEvent(new Event(EVENTS.WORDS_CHANGED));
  }
}

export const wordList = new WordList();

export const refreshList = () => succeeds(() => wordList.refresh());
