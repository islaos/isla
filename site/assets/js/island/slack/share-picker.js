// The screen share picker the pill grows into: screens, windows and a region, with Cancel and Share.
(function () {
  'use strict';

  const { Views, h, glyph, rv, appIcon } = window.Isla;

  // Sample monitors and windows (invented titles), as SharePicker.qml
  // lists them: thumbnails at 0.11875 of the monitor's pixels.
  const SCREENS = [
    { name: 'DP-2', w: 2560, h: 1440, kind: 'code' },
    { name: 'DP-4', w: 1920, h: 1080, kind: 'page' },
  ];
  const WINDOWS = [
    { icon: 'zed', title: 'onboarding.ts, web-app', app: 'Zed' },
    { icon: 'firefox', title: 'Onboarding prototype, Mozilla Firefox', app: 'Firefox' },
    { icon: 'ghostty', title: '~/projects/web-app', app: 'Ghostty' },
    { icon: 'obsidian', title: 'Planning notes, Obsidian', app: 'Obsidian' },
    { icon: 'thunderbird', title: 'Inbox, Thunderbird', app: 'Thunderbird' },
    { icon: 'spotify', title: 'Harbour Lights, Tidewater', app: 'Spotify' },
  ];
  const FACTOR = 0.11875;

  function pickable(cls, children, label) {
    const b = h('button', cls, children);
    b.type = 'button';
    b.setAttribute('aria-label', label);
    return b;
  }

  // ScreenTile.qml: the thumbnail (a sketch of that desktop here), the
  // ring and check when selected, the name over its resolution.
  function screenTile(s) {
    const thumb = h('span', 'i-sp-thumb is-' + s.kind, [h('i', 'i-sp-pill'), h('i', 'i-sp-win'), h('span', 'i-sp-check', glyph('check_bold'))]);
    thumb.style.width = Math.round(s.w * FACTOR) + 'px';
    thumb.style.height = Math.round(s.h * FACTOR) + 'px';
    const caption = h('span', 'i-sp-cap', [h('b', null, s.name), h('span', null, s.w + ' x ' + s.h)]);
    return pickable('i-sp-screen', [thumb, caption], 'Screen ' + s.name + ', ' + s.w + ' x ' + s.h);
  }

  // WindowRow.qml: 357 by 44, radius 12: the app icon, title over app.
  function windowRow(icon, title, detail) {
    return pickable('i-sp-row', [icon, h('span', 'i-sp-row-text', [h('b', null, title), h('span', null, detail)])], title + ', ' + detail);
  }

  function footer(emit) {
    const cancel = h('button', 'i-sp-btn', 'Cancel');
    const share = h('button', 'i-sp-btn is-primary', [glyph('monitor_share'), 'Share']);
    cancel.type = share.type = 'button';
    cancel.addEventListener('click', () => emit('cancel'));
    share.addEventListener('click', () => emit('share'));
    return h('div', 'i-sp-foot', [cancel, share]);
  }

  // Arrows over the grid (screens row, window pairs, region), Enter
  // shares, Esc cancels: SharePickerView.qml's keys.
  function gridRows() {
    const rows = [SCREENS.map((_, i) => i)];
    for (let r = 0; r < WINDOWS.length / 2; r++) rows.push([SCREENS.length + 2 * r, SCREENS.length + 2 * r + 1]);
    rows.push([SCREENS.length + WINDOWS.length]);
    return rows;
  }
  function moved(selected, key) {
    const rows = gridRows();
    const last = SCREENS.length + WINDOWS.length;
    let r = rows.findIndex((row) => row.includes(selected));
    const c = rows[r].indexOf(selected);
    if (key === 'ArrowLeft') return Math.max(0, selected - 1);
    if (key === 'ArrowRight') return Math.min(last, selected + 1);
    r = Math.max(0, Math.min(rows.length - 1, r + (key === 'ArrowUp' ? -1 : 1)));
    return rows[r][Math.min(c, rows[r].length - 1)];
  }

  function section(label, delay, body) {
    return [rv(h('span', 'i-sp-label', label), delay), rv(body, delay + 20, '0.97')];
  }

  // SharePickerView.qml: 760 wide, radius 30. `d.huddle.where` names the
  // huddle in the subtitle; `d.onAction('share', label)` or
  // `d.onAction('cancel')` answers it.
  Views.share_picker = (d) => {
    const where = (d.huddle && d.huddle.where) || '#design';
    const state = { selected: 0 };
    const emit = (id) => d.onAction && d.onAction(id, id === 'share' ? labelOf(state.selected) : '');
    const items = SCREENS.map(screenTile)
      .concat(WINDOWS.map((w) => windowRow(appIcon(w.icon, 24), w.title, w.app)))
      .concat([windowRow(glyph('selection_drag', 'i-sp-glyph'), 'Select a region', 'Drag over any screen')]);
    const select = (i, focus) => {
      state.selected = i;
      items.forEach((b, j) => b.setAttribute('aria-pressed', j === i ? 'true' : 'false'));
      if (focus) items[i].focus({ preventScroll: true });
    };
    items.forEach((b, i) => {
      b.addEventListener('click', () => select(i));
      b.addEventListener('dblclick', () => emit('share'));
    });
    select(0);
    const picker = h('div', 'i-share-picker', [
      rv(h('div', 'i-sp-head', [h('b', null, 'Share your screen'), h('span', null, 'Slack wants to show it in the huddle in ' + where + '.')]), 80),
      ...section('Screens', 100, h('div', 'i-sp-screens', items.slice(0, SCREENS.length))),
      ...section('Windows', 140, h('div', 'i-sp-windows', items.slice(SCREENS.length, -1))),
      ...section('Region', 180, h('div', 'i-sp-windows', items.slice(-1))),
      rv(footer(emit), 220, '0.97'),
    ]);
    picker.setAttribute('role', 'dialog');
    picker.setAttribute('aria-label', 'Share your screen');
    picker.addEventListener('keydown', (e) => {
      if (e.key === 'Escape') emit('cancel');
      else if (e.key === 'Enter' && !e.target.closest('.i-sp-foot')) emit('share');
      else if (e.key.startsWith('Arrow')) select(moved(state.selected, e.key), true);
      else return;
      e.preventDefault();
    });
    return { el: h('div', 'i-view-inner', picker), w: 760, radius: 30, focus: () => items[state.selected].focus({ preventScroll: true }) };
  };

  // What the pill calls the shared source: the screen, the app, or Region.
  function labelOf(i) {
    if (i < SCREENS.length) return SCREENS[i].name;
    if (i < SCREENS.length + WINDOWS.length) return WINDOWS[i - SCREENS.length].app;
    return 'Region';
  }
})();
