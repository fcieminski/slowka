import { SPOKEN_FORMS } from './constants.js';
import { showFailure } from './notice.js';
import { TEXTS } from './texts.js';

const synthesis = window.speechSynthesis;
synthesis?.getVoices();

const localVoice = (language) =>
  synthesis?.getVoices().find((voice) => voice.localService && voice.lang.toLowerCase().startsWith(language));

const spokenText = (word) => (word.spokenForm === SPOKEN_FORMS.READING && word.reading ? word.reading : word.headword);

export function speak(word) {
  const voice = localVoice(word.language);
  if (!voice) {
    showFailure(TEXTS.NO_VOICE);
    return;
  }
  const utterance = new SpeechSynthesisUtterance(spokenText(word));
  utterance.voice = voice;
  utterance.lang = voice.lang;
  synthesis.cancel();
  synthesis.speak(utterance);
}
