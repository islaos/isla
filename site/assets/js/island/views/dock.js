// The panel's dock (Isla's apps and the panel's tools: Capture, search, Features, Settings, power) and its notification list.
(function () {
  'use strict';

  const { h, glyph, rv, appIcon } = window.Isla;

  // IslaState.apps: the island's own apps, round icon-only buttons in the
  // dock, with a count badge when something waits and a dot when running.
  const ISLA_APPS = [
    { id: 'whatsapp', name: 'WhatsApp', shortcut: 'Super+W', badge: 2 },
    { id: 'slack', name: 'Slack', shortcut: 'Super+A', badge: 1, running: true },
    { id: 'spotify', name: 'Spotify', shortcut: 'Super+S', running: true },
    { id: 'files', name: 'Files', shortcut: 'Super+E', icon: 'folder' },
  ];
  // The panel's tools (hub/PanelTools.qml), with each tooltip's hint.
  const SYSTEM = [
    { id: 'capture', icon: 'screenshots', name: 'Capture', shortcut: 'Print' },
    { id: 'search', icon: 'magnify', name: 'Search apps', shortcut: 'Super' },
    { id: 'features', icon: 'island', name: 'Features', shortcut: 'Super+/' },
    { id: 'settings', icon: 'cog', name: 'Settings', shortcut: 'Super+Shift+,' },
    { id: 'power', icon: 'power', name: 'Power', shortcut: '' },
  ];

  // An app's face: its tile picture (`src`) or its glyph.
  function face(item) {
    if (!item.src) return glyph(item.icon || item.id);
    const img = h('img', 'i-dock-img');
    Object.assign(img, { src: item.src, alt: '', width: 22, height: 22, decoding: 'async' });
    return img;
  }

  // One round dock button; `onPick(id)` makes it a real button.
  function dockButton(item, onPick, cls) {
    const tip = h('span', 'i-dock-tip', [h('b', null, item.name), item.shortcut ? h('small', null, item.shortcut) : null]);
    const children = [face(item), tip];
    if (item.badge) children.push(h('span', 'i-dock-badge', String(item.badge)));
    if (item.running) children.push(h('span', 'i-dock-run'));
    const b = h(onPick ? 'button' : 'span', 'i-dock-btn' + (cls ? ' ' + cls : ''), children);
    if (onPick) {
      b.type = 'button';
      b.setAttribute('aria-label', item.shortcut ? `${item.name} (${item.shortcut})` : item.name);
      b.addEventListener('click', (e) => {
        e.stopPropagation();
        onPick(item.id);
      });
    }
    return b;
  }

  // The panel's apps and tools (hub/AppGrid.qml, hub/PanelTools.qml) in
  // one 40 tall row on the panel's fill, the apps at the start and the
  // tools at the end. `d.apps` replaces the sample apps; `d.onApp(id)`
  // opens an app and `d.onTool(id)` runs a tool, else the tools only show
  // their tooltip.
  function dock(d) {
    const apps = h('span', 'i-dock-apps', (d.apps || ISLA_APPS).map((app) => dockButton(app, d.onApp)));
    const sys = h('span', 'i-dock-sys', SYSTEM.map((item) => dockButton(item, d.onTool || null, 'is-quiet')));
    return rv(h('div', 'i-dock', [apps, sys]), 155, '0.97');
  }

  // One recent notification: the app's tile (or a glyph), summary, one line
  // of body, time; a button with `onOpen(n)`.
  function historyRow(n, onOpen) {
    const pic = n.glyph ? glyph(n.glyph) : appIcon(n.app, 32);
    const row = h(onOpen ? 'button' : 'div', 'i-h-row', [
      h('span', 'i-h-pic', pic),
      h('span', 'i-h-text', [h('b', null, n.summary), h('span', null, n.body)]),
      h('small', 'i-h-time', n.time),
    ]);
    if (onOpen) {
      row.type = 'button';
      row.addEventListener('click', (e) => {
        e.stopPropagation();
        onOpen(n);
      });
    }
    return row;
  }

  // A header button, real with `d.onHistory(kind)`.
  function headButton(d, kind, icon, label) {
    const b = h(d.onHistory ? 'button' : 'span', 'i-h-btn', glyph(icon));
    if (!d.onHistory) return b;
    b.type = 'button';
    b.title = label;
    b.setAttribute('aria-label', label);
    b.addEventListener('click', (e) => {
      e.stopPropagation();
      d.onHistory(kind);
    });
    return b;
  }

  // NotificationHistory.qml: a header with the notifications screen,
  // Do not disturb and Clear, then at most three recent rows.
  function history(d) {
    const list = Array.isArray(d.history) ? d.history.slice(0, 3) : [];
    const head = h('div', 'i-h-head', [
      h('b', null, 'Notifications'),
      h('span', 'i-h-buttons', [
        headButton(d, 'screen', 'arrow_expand', 'Notifications'),
        headButton(d, 'dnd', d.dnd ? 'bell_off' : 'bell', 'Do not disturb'),
        headButton(d, 'clear', 'clear_all', 'Clear'),
      ]),
    ]);
    const body = list.length ? list.map((n) => historyRow(n, d.onHistoryRow)) : [h('span', 'i-h-empty', 'No notifications')];
    return rv(h('div', 'i-history', [head].concat(body)), 180, '0.97');
  }

  Object.assign(window.IslaParts, { ISLA_APPS, dock, history });
})();
