// The panel a click on Home opens: clock and status buttons, media, the dock, tray and notifications.
(function () {
  'use strict';

  const { Views, h, glyph, rv } = window.Isla;
  const { TRAY, trayMenu, mediaCard, dock, history } = window.IslaParts;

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
            h('span', 'i-x-weather', [glyph(d.weatherIcon || 'partly_cloudy'), d.temp || '21°']),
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
    return rv(h('div', 'i-tray', apps), 140, '0.97');
  }

  // ExpandedView.qml: 420 wide, radius 34, inset sections concentric with
  // the pill: header, media, the dock, tray, notification history. With
  // `menus`, the tray apps are buttons and their menus (TrayMenu.qml) take
  // the history's place: rows of 34 px in an inset card, hairline
  // separators, a trailing check for toggles, submenus as a drill-in with a
  // back row.
  Views.expanded = (d) => {
    const menus = d.menus || {};
    const trayButtons = {};
    const tray = trayRow(menus, trayButtons, (id, e) => {
      e.preventDefault();
      e.stopPropagation();
      if (api.menuApp === id) api.closeMenu();
      else api.openMenu(id, e.detail === 0);
    });
    const menuHost = h('div', 'i-menu-host');
    const children = [header(d)];
    if (d.music !== false) children.push(mediaCard(d.track, 100));
    children.push(dock(d), tray, history(d), menuHost);
    const el = h('div', 'i-view-inner i-expanded', children);
    const api = { el, w: 420, radius: 34, onResize: null, menuApp: null, stack: [] };
    return trayMenu(api, { d, menus, trayButtons, menuHost, el });
  };
})();
