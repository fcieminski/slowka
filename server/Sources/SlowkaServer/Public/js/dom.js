export function element(tag, properties = {}, ...children) {
  const node = document.createElement(tag);
  const { dataset, attributes, ...rest } = properties;
  Object.assign(node, rest);
  Object.assign(node.dataset, dataset);
  for (const [name, value] of Object.entries(attributes ?? {})) node.setAttribute(name, value);
  node.append(...children.filter((child) => child !== null));
  return node;
}

export const button = (label, onclick, className = '') => element('button', { type: 'button', className, onclick }, label);

export const link = (label, href, className = '') => element('a', { href, className }, label);

export const externalLink = (label, href) =>
  element('a', { href, target: '_blank', rel: 'noopener noreferrer' }, label);

export const labelled = (label, field) => element('label', { className: 'field' }, element('span', {}, label), field);

export const section = (title, ...nodes) => element('section', {}, element('h2', {}, title), ...nodes);

export const hint = (text) => element('p', { className: 'hint' }, text);
