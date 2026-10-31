// The web apps' frame in the pill (apps/web/WebAppView.qml): the page inset, its zoom keys, and the small parts the chat apps share.
(function () {
  'use strict';

  const { h, rv } = window.Isla;

  // IslaState.zoomApp's steps; the page keeps its layout width and the
  // pill grows with the zoom, up to 0.9 of a 2560 by 1440 monitor wide
  // and 0.8 of it tall.
  const STEPS = [0.9, 1, 1.1, 1.2, 1.3, 1.4, 1.5, 1.6, 1.75, 2];
  const INSET = 10;
  const TOP = 4;
  const MAX_W = 2304;
  const MAX_H = 1152;

  // The next step for `step` ('in', 'out', 'reset'), held where the page
  // `width` would outgrow the monitor.
  function stepped(zoom, step, width) {
    if (step === 'reset') return 1;
    const i = STEPS.indexOf(zoom);
    const next = STEPS[Math.max(0, Math.min(STEPS.length - 1, i + (step === 'in' ? 1 : -1)))];
    return Math.ceil(width * next) + 2 * INSET <= MAX_W ? next : zoom;
  }

  // Ctrl+= / Ctrl++ / Ctrl+- / Ctrl+0 (/apps/web/js/zoom.js).
  function zoomStep(e) {
    if (!e.ctrlKey || e.altKey || e.metaKey) return '';
    if (['=', '+'].includes(e.key) || e.code === 'NumpadAdd') return 'in';
    if (e.key === '-' || e.code === 'NumpadSubtract') return 'out';
    if (e.key === '0' || e.code === 'Numpad0') return 'reset';
    return '';
  }

  // The view around a page: `base` is the app's size on a 1440p monitor
  // ([width, height]), `page` the page element, `cls` the view's class.
  // Returns the view object the Island measures; `api.zoom` is the step.
  function frame(base, page, cls) {
    const [baseW, baseH] = base;
    const width = baseW - 2 * INSET;
    const el = h('div', 'i-view-inner xa-web ' + cls, rv(page, 60, '0.97'));
    page.classList.add('xa-page');
    const view = { el, w: baseW, h: baseH, radius: 28, onResize: null, zoom: 1 };
    const apply = () => {
      view.w = Math.ceil(width * view.zoom) + 2 * INSET;
      view.h = Math.min(MAX_H, Math.round((view.w * baseH) / baseW));
      page.style.width = width + 'px';
      page.style.height = (view.h - TOP - INSET) / view.zoom + 'px';
      page.style.zoom = String(view.zoom);
      if (view.onResize) view.onResize();
    };
    el.addEventListener(
      'keydown',
      (e) => {
        const step = zoomStep(e);
        if (!step) return;
        e.preventDefault();
        e.stopPropagation();
        view.zoom = stepped(view.zoom, step, width);
        apply();
      },
      true
    );
    apply();
    return view;
  }

  function button(cls, children, label, run) {
    const b = h('button', cls, children);
    b.type = 'button';
    if (label) b.setAttribute('aria-label', label);
    b.addEventListener('click', (e) => {
      e.stopPropagation();
      run(e);
    });
    return b;
  }

  // A disc with a person's or a group's initials on their tone.
  function avatar(who, size, cls) {
    const initials = who.name
      .split(/\s+/)
      .filter((w) => /^\p{L}/u.test(w))
      .map((w) => w.charAt(0))
      .join('')
      .slice(0, 2);
    const a = h('span', 'xa-av' + (cls ? ' ' + cls : ''), initials);
    a.style.setProperty('--tone', who.tone);
    a.style.setProperty('--size', size + 'px');
    a.setAttribute('aria-hidden', 'true');
    return a;
  }

  // The visitor's clock, for what they send.
  const clock = () => {
    const d = new Date();
    return String(d.getHours()).padStart(2, '0') + ':' + String(d.getMinutes()).padStart(2, '0');
  };

  // A message field: Enter hands its text to `send` and empties it.
  function field(cls, placeholder, send) {
    const input = h('input', cls);
    input.type = 'text';
    input.placeholder = placeholder;
    input.setAttribute('aria-label', placeholder);
    input.autocomplete = 'off';
    input.spellcheck = false;
    input.addEventListener('keydown', (e) => {
      if (e.key !== 'Enter' || e.shiftKey || e.isComposing) return;
      e.preventDefault();
      const text = input.value.trim();
      if (!text) return;
      input.value = '';
      input.dispatchEvent(new Event('input'));
      send(text);
    });
    return input;
  }

  // Runs `redraw` and puts the keyboard back on the button it was on (the
  // same label), so redrawing a list never drops the focus.
  function keepFocus(page, redraw) {
    const was = document.activeElement;
    const label = was && was.tagName === 'BUTTON' && page.contains(was) ? was.getAttribute('aria-label') : null;
    redraw();
    if (!label) return;
    const again = [...page.querySelectorAll('button')].find((b) => b.getAttribute('aria-label') === label);
    if (again) again.focus({ preventScroll: true });
  }

  window.IslaParts.webPage = { frame, button, avatar, clock, field, keepFocus };
})();
