import { api } from './api.js';

const site = await api.site();

for (const node of document.querySelectorAll('[data-site]')) {
  const value = site[node.dataset.site];
  if (!value) continue;
  node.textContent = value;
  if (node instanceof HTMLAnchorElement) node.href = `mailto:${value}`;
}
for (const node of document.querySelectorAll('[data-shown-with]')) node.hidden = !site[node.dataset.shownWith];
