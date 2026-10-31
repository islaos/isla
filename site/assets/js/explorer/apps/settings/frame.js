// The Settings app's frame: its sections (apps/settings/sections.js), the sidebar with Close and the group labels, and where a target or a feature lands.
(function () {
  'use strict';

  const { h, rv } = window.Isla;
  const st = window.IslaParts.st;

  // sections.js, in sidebar order; Lock and idle shows where the lock runs,
  // as it does on islaOS.
  const GROUPS = [
    { title: 'System', items: [
      ['network', 'Network', 'wifi'],
      ['bluetooth', 'Bluetooth', 'bluetooth'],
      ['sound', 'Sound', 'volume_high'],
      ['displays', 'Displays', 'monitor'],
      ['power', 'Power', 'power'],
      ['location', 'Location', 'map_marker'],
    ] },
    { title: 'Look', items: [
      ['appearance', 'Appearance', 'palette'],
      ['wallpaper', 'Wallpaper', 'pictures'],
    ] },
    { title: 'Session', items: [
      ['lockidle', 'Lock and idle', 'lock'],
      ['keyboard', 'Keyboard', 'translate'],
      ['privacy', 'Clipboard and privacy', 'clipboard'],
    ] },
    { title: 'Isla', items: [
      ['island', 'Island settings', 'island'],
      ['mail', 'Mail', 'mail'],
      ['features', 'Features', 'compass_outline'],
      ['about', 'About', 'information'],
    ] },
  ].map((grp) => ({ title: grp.title, items: grp.items.map(([id, title, glyph]) => ({ id, title, glyph })) }));
  const ALL = GROUPS.flatMap((grp) => grp.items);

  // The section a feature of the registry lives in, when Settings has one.
  const FEATURE_PAGE = {
    wallpaper: ['wallpaper', 'shaders', 'videos', 'workshop', 'wallhaven'],
    appearance: ['dark', 'appearance'],
    keyboard: ['keyboard'],
    sound: ['sound', 'media-keys'],
    network: ['network', 'vpn', 'tailscale'],
    bluetooth: ['bluetooth'],
    displays: ['display', 'displays', 'night', 'monitors-off'],
    power: ['power-mode', 'awake', 'game'],
    location: ['location'],
    privacy: ['privacy', 'clipboard', 'inuse'],
    lockidle: ['lock', 'lockidle'],
    island: ['island', 'size', 'demo', 'pin', 'keep-open', 'glances', 'edit'],
    mail: ['mail-notifications'],
    features: ['features', 'settings'],
    about: ['nixos'],
  };
  const pageOfFeature = (id) => Object.keys(FEATURE_PAGE).find((page) => FEATURE_PAGE[page].includes(id)) || null;

  // A target is a section id, { page } or { feature }: { page, query }, the
  // query filling Features' search for a feature with no section of its own.
  function resolve(target) {
    if (!target) return null;
    if (typeof target === 'string') return ALL.some((s) => s.id === target) ? { page: target } : resolve({ feature: target });
    if (target.page) return resolve(target.page);
    if (!target.feature) return null;
    const page = pageOfFeature(target.feature);
    if (page) return { page };
    const entry = window.IslaFeatures && window.IslaFeatures.byId(target.feature);
    return { page: 'features', query: entry ? entry.name : '' };
  }

  // side/Sidebar.qml: Close and "Settings", then the sections under their
  // group labels; Up and Down walk the sections, Home and End jump.
  function sidebar(onPick, onClose) {
    const close = st.button('st-round', st.g('close'), onClose);
    close.setAttribute('aria-label', 'Close');
    const nav = h('nav', 'st-side-nav');
    nav.setAttribute('aria-label', 'Settings sections');
    const buttons = {};
    for (const grp of GROUPS) {
      nav.append(h('span', 'st-side-label', grp.title));
      for (const s of grp.items) {
        const b = st.button('st-side-item', [st.g(s.glyph), h('span', null, s.title)], () => onPick(s.id));
        b.dataset.id = s.id;
        buttons[s.id] = b;
        nav.append(b);
      }
    }
    nav.addEventListener('keydown', (e) => {
      const list = ALL.map((s) => buttons[s.id]);
      const i = list.indexOf(document.activeElement);
      const to = { ArrowDown: i + 1, ArrowUp: i - 1, Home: 0, End: list.length - 1 }[e.key];
      if (i < 0 || to === undefined) return;
      e.preventDefault();
      const next = list[(to + list.length) % list.length];
      next.focus();
      onPick(next.dataset.id);
    });
    const el = rv(h('aside', 'st-side', [h('div', 'st-side-head', [close, h('b', null, 'Settings')]), nav]), 60, '0.97');
    return {
      el,
      mark(id) {
        for (const [key, b] of Object.entries(buttons)) {
          const on = key === id;
          b.classList.toggle('is-current', on);
          if (on) b.setAttribute('aria-current', 'page');
          else b.removeAttribute('aria-current');
          b.tabIndex = on ? 0 : -1;
        }
      },
    };
  }

  window.IslaParts.stFrame = { GROUPS, ALL, resolve, sidebar, pageOfFeature };
  // Each page's builder by section id, (c) => node, filled by pages/.
  window.IslaParts.stPages = {};
})();
