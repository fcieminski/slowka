const report = () => {
  if (!document.hasFocus()) return;
  clearInterval(waiting);
  getSelection().selectAllChildren(document.getElementById('word'));
  fetch('ready', { method: 'POST' });
};
const waiting = setInterval(report, 200);
