const selectWord = () => {
  const word = document.getElementById('word');
  if (word instanceof HTMLInputElement) {
    word.focus();
    word.select();
  } else {
    getSelection().selectAllChildren(word);
  }
  fetch('ready', { method: 'POST' });
};
const waiting = setInterval(() => {
  if (!document.hasFocus()) return;
  clearInterval(waiting);
  selectWord();
}, 200);
addEventListener('keydown', ({ key }) => {
  if (key !== 'F2') return;
  getSelection().removeAllRanges();
  setTimeout(selectWord, 200);
});
