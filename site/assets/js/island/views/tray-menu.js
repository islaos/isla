// The tray menus of the expanded island: rows, checks, drill-in submenus and their keys.
(function () {
  'use strict';

  const { h, glyph, rv } = window.Isla;

  // The tray apps of ExpandedView.qml; with `menus` they open TrayMenu.qml.
  const TRAY = [
    { id: 'slack', name: 'Slack', cls: 'i-tray-slack' },
    { id: 'spotify', name: 'Spotify', cls: 'i-tray-spotify' },
    { id: 'package', name: 'Updates', cls: 'i-faint' },
  ];

  function row(opts) {
    const b = h('button', 'i-m-row' + (opts.bold ? ' is-bold' : ''), [
      opts.lead ? glyph(opts.lead, 'i-m-lead') : null,
      h('span', 'i-m-label', opts.label),
      opts.trail ? glyph(opts.trail, 'i-m-trail' + (opts.on ? ' is-on' : '')) : null,
    ]);
    b.type = 'button';
    b.setAttribute('role', opts.role || 'menuitem');
    if (opts.role === 'menuitemcheckbox' || opts.role === 'menuitemradio') b.setAttribute('aria-checked', opts.on ? 'true' : 'false');
    if (opts.sub) b.setAttribute('aria-haspopup', 'menu');
    // Focus follows a real click or key; a scripted one leaves it alone.
    b.addEventListener('click', (e) => {
      e.stopPropagation();
      opts.run(e.isTrusted);
    });
    return b;
  }

  // One menu entry: a submenu drills in, anything else runs and closes.
  function entryRow(api, entry, render, emit) {
    const role = entry.radio ? 'menuitemradio' : entry.check !== undefined ? 'menuitemcheckbox' : 'menuitem';
    const on = entry.radio ? entry.on : entry.check;
    return row({
      label: entry.label,
      role,
      on,
      sub: !!entry.children,
      trail: on ? (entry.radio ? 'radio' : 'check') : entry.children ? 'chevron_right' : null,
      run: (focus) => {
        if (entry.children) {
          api.stack.push(entry);
          render(focus);
          emit('drill', { entry });
          return;
        }
        emit('run', { entry, path: api.stack.map((s) => s.label) });
        api.closeMenu(focus);
      },
    });
  }

  // Arrows move between rows, Esc goes one level up.
  function menuKeys(api, card) {
    card.addEventListener('keydown', (e) => {
      const rows = Array.from(card.querySelectorAll('.i-m-row'));
      const i = rows.indexOf(document.activeElement);
      if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
        e.preventDefault();
        const next = rows[(i + (e.key === 'ArrowDown' ? 1 : -1) + rows.length) % rows.length];
        next.focus();
      } else if (e.key === 'Escape') {
        e.preventDefault();
        e.stopPropagation();
        api.back(true);
      }
    });
  }

  // Gives the expanded view `api` its menu methods; `parts` holds the
  // view's data, tray buttons, menu host and root element.
  function trayMenu(api, parts) {
    const { d, menus, trayButtons, menuHost, el } = parts;
    const emit = (type, detail) => d.onMenu && d.onMenu(Object.assign({ type, app: api.menuApp }, detail));
    const render = (focus) => {
      const top = api.stack.length ? api.stack[api.stack.length - 1] : null;
      const entries = top ? top.children : menus[api.menuApp];
      const card = h('div', 'i-menu');
      card.setAttribute('role', 'menu');
      card.setAttribute('aria-label', top ? top.label : TRAY.find((a) => a.id === api.menuApp).name);
      if (top) card.append(row({ lead: 'chevron_left', label: top.label, bold: true, run: (f) => api.back(f) }));
      for (const entry of entries) {
        card.append(entry.sep ? h('span', 'i-m-sep') : entryRow(api, entry, render, emit));
      }
      menuKeys(api, card);
      menuHost.replaceChildren(card);
      // Enter like Reveal.qml: from a slight shrink and blur, after 40 ms.
      rv(card, 40, '0.97');
      card.classList.add('is-entering');
      void card.offsetWidth;
      card.classList.remove('is-entering');
      if (focus) card.querySelector('.i-m-row').focus({ preventScroll: true });
      if (api.onResize) api.onResize();
    };

    api.openMenu = (app, focus) => {
      api.menuApp = app;
      api.stack = [];
      el.classList.add('has-menu');
      Object.entries(trayButtons).forEach(([id, b]) => b.setAttribute('aria-expanded', id === app ? 'true' : 'false'));
      render(focus);
      emit('open');
    };
    api.closeMenu = (focus) => {
      if (!api.menuApp) return;
      const app = api.menuApp;
      api.menuApp = null;
      api.stack = [];
      el.classList.remove('has-menu');
      menuHost.replaceChildren();
      Object.values(trayButtons).forEach((b) => b.setAttribute('aria-expanded', 'false'));
      if (focus && trayButtons[app]) trayButtons[app].focus({ preventScroll: true });
      if (api.onResize) api.onResize();
      if (d.onMenu) d.onMenu({ type: 'close', app });
    };
    // Esc and the back row: one level up, or away at the top level.
    api.back = (focus) => {
      if (api.stack.length) {
        const left = api.stack.pop();
        render(focus);
        emit('back', { entry: left });
      } else api.closeMenu(focus);
    };
    return api;
  }

  Object.assign(window.IslaParts, { TRAY, trayMenu });
})();
