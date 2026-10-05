// Helpers: path labels, buttons, keycaps, scrolling, local geometry and ids.
(function () {
  'use strict';

  const { h } = window.Isla;
  const { Store } = window.IslaFiles;

  const tidy = (path) => (path.startsWith('~') ? path : path.replace(/^\/media\/usb/, 'USB drive').replace(/^\/media\/backup/, 'Backup disk'));
  const nameOfPath = (path) => {
    if (path === '~') return 'Home';
    if (path === 'recent:') return 'Recent';
    if (path === 'trash:') return 'Trash';
    const node = Store.get(path);
    return node ? node.name : path.split('/').pop();
  };
  // "Documents / Apartment", for search hits and the picker.
  const parentLabel = (node) => {
    const p = node.from || (node.parent ? node.parent.path : '');
    if (p === '~') return 'Home';
    return tidy(p).replace(/^~\//, '').split('/').join(' / ');
  };
  function button(cls, children, label, run) {
    const b = h('button', cls, children);
    b.type = 'button';
    if (label) b.setAttribute('aria-label', label);
    if (run)
      b.addEventListener('click', (e) => {
        e.stopPropagation();
        run(e);
      });
    return b;
  }
  function keycaps(keys, text) {
    return h('span', 'fk-hint', [...keys.map((k) => h('kbd', 'fk', k)), h('span', null, text)]);
  }
  // Scrolls `child` into view inside `box` (its offset parent) only, never
  // the page.
  function ensureVisible(box, child) {
    if (!box || !child) return;
    const top = child.offsetTop;
    if (top < box.scrollTop) box.scrollTop = top - 4;
    else if (top + child.offsetHeight > box.scrollTop + box.clientHeight) box.scrollTop = top + child.offsetHeight - box.clientHeight + 4;
  }
  // A node's box in the view's own (unscaled) pixels.
  function localRect(el, node) {
    const r = el.getBoundingClientRect();
    const k = r.width / el.offsetWidth || 1;
    const b = node.getBoundingClientRect();
    return { x: (b.left - r.left) / k, y: (b.top - r.top) / k, w: b.width / k, h: b.height / k };
  }
  // Pointer position in the view's own (unscaled) pixels.
  function localPoint(el, e) {
    const r = el.getBoundingClientRect();
    const k = r.width / el.offsetWidth || 1;
    return { x: (e.clientX - r.left) / k, y: (e.clientY - r.top) / k };
  }
  // One counter for element ids and job ids alike.
  let uid = 0;
  const nextUid = () => ++uid;
  const nextId = (p) => p + '-' + nextUid();
  const isTyping = (e) => e.target instanceof HTMLInputElement || e.target instanceof HTMLTextAreaElement || e.target instanceof HTMLSelectElement;

  Object.assign(window.IslaFiles, { tidy, nameOfPath, parentLabel, button, keycaps, ensureVisible, localRect, localPoint, nextId, nextUid, isTyping });
})();
