// The hover panel: clock and quick buttons, media, the island's apps, tray and history.
(function () {
  'use strict';

  const { Views, h, glyph, rv, appIcon } = window.Isla;
  const { TRAY, trayMenu, mediaCard } = window.IslaParts;

  // IslaState.apps: the island's own apps, buttons in the hover panel.
  const ISLA_APPS = [
    { id: 'whatsapp', name: 'WhatsApp', shortcut: 'Super+W' },
    { id: 'spotify', name: 'Spotify', shortcut: 'Super+S' },
    { id: 'files', name: 'Files', shortcut: 'Super+E' },
  ];

  function circleButton(icon, opts) {
    const b = h('span', 'i-circle' + (opts && opts.accent ? ' is-accent' : ''), glyph(icon));
    if (opts && opts.ring !== undefined) {
      const svg = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
      svg.setAttribute('viewBox', '0 0 40 40');
      svg.setAttribute('class', 'i-ring');
      const len = 2 * Math.PI * 18;
      svg.innerHTML = `<circle cx="20" cy="20" r="18" pathLength="${len}" stroke-dasharray="${len * opts.ring} ${len}" />`;
      b.append(svg);
    }
    return b;
  }

  function header(d) {
    return rv(
      h('div', 'i-x-header', [
        h('div', 'i-x-time', [
          h('div', 'i-x-clockrow', [
            h('b', 'i-x-clock', d.time || '22:45'),
            h('span', 'i-x-weather', [glyph('cloudy'), '20°']),
          ]),
          h('span', 'i-x-date', d.date || 'Sunday, October 4'),
        ]),
        h('div', 'i-x-buttons', [
          circleButton('wifi', { accent: true }),
          circleButton('volume_medium', { ring: 0.64 }),
          circleButton('bluetooth', { accent: true }),
        ]),
      ]),
      60
    );
  }

  // The tray row; apps with a menu become buttons in `trayButtons`, and a
  // click or right click on one calls `toggle(id, event)`.
  function trayRow(menus, trayButtons, toggle) {
    const apps = h(
      'span',
      'i-tray-apps',
      TRAY.map((app) => {
        if (!menus[app.id]) return glyph(app.id, app.cls);
        const b = h('button', 'i-tray-app', glyph(app.id, app.cls));
        b.type = 'button';
        b.setAttribute('aria-label', app.name + ' menu');
        b.setAttribute('aria-haspopup', 'menu');
        b.setAttribute('aria-expanded', 'false');
        const onToggle = (e) => toggle(app.id, e);
        b.addEventListener('click', onToggle);
        b.addEventListener('contextmenu', onToggle);
        trayButtons[app.id] = b;
        return b;
      })
    );
    return rv(
      h('div', 'i-tray', [apps, h('span', 'i-tray-sys', [glyph('collapse'), glyph('cog'), glyph('power')])]),
      140,
      '0.97'
    );
  }

  // One pill per island app sharing the row; hovering one lifts its name
  // to show the keybind under it. With `onApp` they are buttons.
  function islaApps(d) {
    const pill = (app) => {
      const mark = h('span', 'i-app-mark', appIcon(app.id, 22));
      if (app.id === 'whatsapp' && d.unread !== false) mark.append(h('span', 'i-app-dot'));
      const children = [mark, h('span', 'i-app-label', [h('b', null, app.name), h('small', null, app.shortcut)])];
      if (!d.onApp) return h('span', 'i-app', children);
      const b = h('button', 'i-app', children);
      b.type = 'button';
      b.setAttribute('aria-label', `Open ${app.name} (${app.shortcut})`);
      b.addEventListener('click', (e) => {
        e.stopPropagation();
        d.onApp(app.id);
      });
      return b;
    };
    return rv(h('div', 'i-apps', ISLA_APPS.map(pill)), 155, '0.97');
  }

  // ExpandedView.qml: 420 wide, radius 34, inset sections concentric with
  // the pill: header, media, the island's own apps, tray, notification
  // history. With `menus`, the tray apps are buttons and their menus
  // (TrayMenu.qml) take the history's place: rows of 34 px in an inset
  // card, hairline separators, a trailing check for toggles, submenus as a
  // drill-in with a back row.
  Views.expanded = (d) => {
    const menus = d.menus || {};
    const trayButtons = {};
    const tray = trayRow(menus, trayButtons, (id, e) => {
      e.preventDefault();
      e.stopPropagation();
      if (api.menuApp === id) api.closeMenu();
      else api.openMenu(id, e.detail === 0);
    });
    const history = rv(
      h('div', 'i-history', [h('span', null, d.history || 'No notifications'), glyph('bell')]),
      180,
      '0.97'
    );
    const menuHost = h('div', 'i-menu-host');
    const children = [header(d)];
    if (d.music !== false) children.push(mediaCard(d.track, 100));
    children.push(islaApps(d), tray, history, menuHost);
    const el = h('div', 'i-view-inner i-expanded', children);
    const api = { el, w: 420, radius: 34, onResize: null, menuApp: null, stack: [] };
    return trayMenu(api, { d, menus, trayButtons, menuHost, el });
  };
})();
