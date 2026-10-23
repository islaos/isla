// The panel's dock (Isla's apps, search, the pin, settings, power) and its notification list.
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
    { id: 'search', icon: 'magnify', name: 'Search apps', shortcut: 'Super' },
    { id: 'pin', icon: 'arrow_collapse_h', name: 'Expanded pill', shortcut: '' },
    { id: 'settings', icon: 'cog', name: 'Island settings', shortcut: '' },
    { id: 'power', icon: 'power', name: 'Power', shortcut: '' },
  ];

  // One round dock button; `onPick(id)` makes it a real button.
  function dockButton(item, onPick, cls) {
    const tip = h('span', 'i-dock-tip', [h('b', null, item.name), item.shortcut ? h('small', null, item.shortcut) : null]);
    const children = [glyph(item.icon || item.id), tip];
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
  // one 40 tall row on the panel's fill, the apps at the start and search,
  // the pin, settings and power at the end. `d.onApp(id)` opens an
  // app; the system buttons only show their tooltip here.
  function dock(d) {
    const apps = h('span', 'i-dock-apps', ISLA_APPS.map((app) => dockButton(app, d.onApp)));
    const pinned = d.pinned ? Object.assign({}, SYSTEM[1], { icon: 'arrow_expand_h' }) : SYSTEM[1];
    const system = [SYSTEM[0], pinned, SYSTEM[2], SYSTEM[3]];
    const sys = h('span', 'i-dock-sys', system.map((item) => dockButton(item, null, 'is-quiet')));
    return rv(h('div', 'i-dock', [apps, sys]), 155, '0.97');
  }

  // One recent notification: the app's tile, summary, one line of body, time.
  function historyRow(n) {
    return h('div', 'i-h-row', [
      h('span', 'i-h-pic', appIcon(n.app, 32)),
      h('span', 'i-h-text', [h('b', null, n.summary), h('span', null, n.body)]),
      h('small', 'i-h-time', n.time),
    ]);
  }

  // NotificationHistory.qml: a header with the notifications screen,
  // Do not disturb and Clear, then at most three recent rows.
  function history(d) {
    const list = Array.isArray(d.history) ? d.history.slice(0, 3) : [];
    const head = h('div', 'i-h-head', [
      h('b', null, 'Notifications'),
      h('span', 'i-h-buttons', [
        h('span', 'i-h-btn', glyph('arrow_expand')),
        h('span', 'i-h-btn', glyph(d.dnd ? 'bell_off' : 'bell')),
        h('span', 'i-h-btn', glyph('clear_all')),
      ]),
    ]);
    const body = list.length ? list.map(historyRow) : [h('span', 'i-h-empty', 'No notifications')];
    return rv(h('div', 'i-history', [head].concat(body)), 180, '0.97');
  }

  Object.assign(window.IslaParts, { ISLA_APPS, dock, history });
})();
