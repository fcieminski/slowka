import { element } from './dom.js';

const segment = ({ base, ruby }) =>
  ruby ? element('ruby', {}, base, element('rt', {}, ruby)) : document.createTextNode(base);

export const rubyText = (segments) => segments.map(segment);

export const sentenceText = (pieces) =>
  pieces.map((piece) =>
    element(piece.isWord ? 'mark' : 'span', {}, ...rubyText(piece.segments)),
  );
