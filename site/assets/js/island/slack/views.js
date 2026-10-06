// The Slack view the pill grows into (Super+A): Slack redrawn in Isla's design, with Isla's right-click menu.
(function () {
  'use strict';

  const { Views, h, rv } = window.Isla;
  const { topBar, rail, sidebar, channel, pageMenu, fieldEntries, pageEntries } = window.IslaParts.slack;

  const SUGGESTIONS = ['invite', 'invites', 'invert'];

  // Client pixels to the page frame's own (the island is scaled).
  function local(frame, x, y) {
    const r = frame.getBoundingClientRect();
    const s = r.width / frame.offsetWidth || 1;
    return { x: (x - r.left) / s, y: (y - r.top) / s, inside: x >= r.left && x <= r.right && y >= r.top && y <= r.bottom };
  }

  // A right click, or the menu key on the draft: the composer gets the
  // spelling and edit entries (at the misspelled word when the keyboard
  // asked), the rest of the page Back, Forward and Reload.
  function onContextMenu(e, ctx) {
    const { frame, menu, compose } = ctx;
    e.preventDefault();
    let at = local(frame, e.clientX, e.clientY);
    const inField = !!e.target.closest('.sk-composer');
    const keyboard = !at.inside || (e.clientX === 0 && e.clientY === 0);
    if (inField && keyboard) {
      const word = (compose.miss || compose.draft).getBoundingClientRect();
      at = local(frame, word.left, word.bottom + 4);
    }
    const fix = (word) => {
      compose.fix(word);
      ctx.emit('fixed', { word });
    };
    const entries = inField ? fieldEntries(compose.miss ? SUGGESTIONS : [], fix) : pageEntries();
    menu.open(at.x, at.y, entries);
    ctx.emit('menu', { spelling: inField && !!compose.miss });
  }

  // apps/slack/SlackView.qml: the pill grows into a 1180 by 780 panel
  // (radius 28) with Slack's page inset 10 (4 at the top), restyled by
  // apps/slack/web/css. `d.onEvent({ type })` hears 'menu' and 'fixed'.
  Views.slack = (d) => {
    const ch = channel();
    const frame = h('div', 'sk-page', [topBar(), h('div', 'sk-body', [rail(), sidebar(), ch.el])]);
    const menu = pageMenu(frame);
    const ctx = { frame, menu, compose: ch.compose, emit: (type, detail) => d.onEvent && d.onEvent(Object.assign({ type }, detail)) };
    frame.addEventListener('contextmenu', (e) => onContextMenu(e, ctx));
    // The menu key or Shift+F10 on the draft opens it at the misspelled word.
    ch.compose.draft.addEventListener('keydown', (e) => {
      if (e.key !== 'ContextMenu' && !(e.shiftKey && e.key === 'F10')) return;
      onContextMenu({ preventDefault: () => e.preventDefault(), target: e.target, clientX: 0, clientY: 0 }, ctx);
    });
    ch.list.addEventListener('scroll', () => menu.close(false), { passive: true });
    const el = h('div', 'i-view-inner sk-app', rv(frame, 60, '0.97'));
    return {
      el,
      w: 1180,
      h: 780,
      radius: 28,
      closeMenu: () => menu.close(false),
      focusDraft: () => ch.compose.draft.focus({ preventScroll: true }),
    };
  };
})();
