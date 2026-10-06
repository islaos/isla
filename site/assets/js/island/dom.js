// Small DOM builders the island's views share: elements, glyphs, reveals, art and app tiles.
(function () {
  'use strict';

  const G = window.Isla.G;

  // The Isla icon theme's app tiles in assets/img/icons/, found from the
  // assets/js/ folder holding this script: the same for the split scripts
  // (assets/js/island/) and the deployed bundle (assets/js/island.js).
  const SCRIPT = (document.currentScript && document.currentScript.src) || location.href;
  const ICONS = new URL('../img/icons/', SCRIPT.replace(/\/js\/(?!.*\/js\/).*$/, '/js/')).href;
  function appIcon(name, size) {
    const img = document.createElement('img');
    img.className = 'i-appicon';
    img.src = ICONS + name + '.svg';
    img.alt = '';
    img.width = img.height = size || 22;
    img.decoding = 'async';
    return img;
  }

  function h(tag, cls, children) {
    const node = document.createElement(tag);
    if (cls) node.className = cls;
    if (children !== undefined) {
      for (const c of [].concat(children)) {
        if (c === null || c === undefined || c === false) continue;
        node.append(c instanceof Node ? c : document.createTextNode(String(c)));
      }
    }
    return node;
  }
  function glyph(name, cls) {
    const node = h('span', 'ig' + (cls ? ' ' + cls : ''), G[name]);
    node.setAttribute('aria-hidden', 'true');
    return node;
  }
  // Reveal wrapper: `delay` staggers siblings, like Reveal.qml.
  function rv(node, delay, from) {
    node.classList.add('rv');
    node.style.setProperty('--d', (delay || 0) + 'ms');
    if (from) node.style.setProperty('--from', from);
    return node;
  }
  function art(tone, size, radius, icon) {
    const node = h('span', 'i-art', glyph(icon || 'note'));
    node.style.setProperty('--tone', tone || '#3d5a2a');
    node.style.width = node.style.height = size + 'px';
    node.style.borderRadius = radius + 'px';
    node.style.fontSize = Math.round(size * 0.46) + 'px';
    return node;
  }
  function waveform() {
    const w = h('span', 'i-wave');
    for (let i = 0; i < 4; i++) w.append(h('i'));
    w.setAttribute('aria-hidden', 'true');
    return w;
  }

  Object.assign(window.Isla, { h, glyph, rv, art, waveform, appIcon });
})();
