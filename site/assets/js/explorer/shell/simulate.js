// The Simulate menu beside Features: every app's sample notifications and a few system events; picking a row fires it on the desk as the shell would.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;
  const { $ } = window.IslaSite;
  const X = window.IslaExplorer;

  // System events, each as the shell raises it.
  const SYSTEM = [
    { label: 'A meeting starting soon', run: () => X.open('meeting', { soon: true }) },
    {
      label: 'Low battery',
      run: () => X.notify.post({ glyph: 'battery_alert', n: { summary: 'Battery low', body: '9% left on Keychron K3, about 40 min', icon: 'battery_alert', tone: '#c40e35', critical: true } }),
    },
    {
      label: 'A NixOS switch done',
      run: () => X.notify.post({ glyph: 'nix', n: { summary: 'NixOS switch done', body: 'Generation 412 is active.', icon: 'nix', actions: ['Show log'] }, onAction: () => true }),
    },
    {
      label: 'A timer ending',
      run: () => {
        Object.assign(X.pill.data.timer, { left: 3, total: 300, running: true, done: false });
        X.pill.show('timer');
        X.say('Three seconds left on the Tea timer: watch it ring.');
      },
    },
  ];

  const button = $('#ex-sim');
  let menu = null;

  function row(label, run, icon) {
    const b = h('button', 'ex-sim-row', [icon ? h('img', null) : null, label]);
    if (icon) Object.assign(b.firstChild, { src: icon, alt: '', width: 20, height: 20 });
    b.type = 'button';
    b.setAttribute('role', 'menuitem');
    b.addEventListener('click', () => {
      close(false);
      run();
    });
    return b;
  }

  // Grouped by app, in registration order, then the system group.
  function build() {
    const groups = [];
    window.IslaApps.list.forEach((app) => {
      if (!app.samples.length) return;
      groups.push(h('div', 'ex-sim-group', [h('h4', null, app.name), ...app.samples.map((s) => row(s.label, () => X.notify.deliver(app, s), app.icon))]));
    });
    groups.push(h('div', 'ex-sim-group', [h('h4', null, 'System'), ...SYSTEM.map((s) => row(s.label, s.run))]));
    const el = h('div', 'ex-sim', [h('p', 'ex-sim-note', [glyph('bell'), 'Sends one to the desk, as it would arrive.']), ...groups]);
    el.setAttribute('role', 'menu');
    el.setAttribute('aria-label', 'Simulate');
    el.addEventListener('keydown', keys);
    return el;
  }

  function keys(e) {
    const rows = Array.from(menu.querySelectorAll('.ex-sim-row'));
    const i = rows.indexOf(document.activeElement);
    const to = { ArrowDown: i + 1, ArrowUp: i - 1, Home: 0, End: rows.length - 1 }[e.key];
    if (to !== undefined) {
      e.preventDefault();
      rows[(to + rows.length) % rows.length].focus();
    } else if (e.key === 'Escape') {
      e.preventDefault();
      e.stopPropagation();
      close(true);
    }
  }

  function outside(e) {
    if (menu && !menu.contains(e.target) && e.target !== button && !button.contains(e.target)) close(false);
  }

  function open() {
    X.map.close();
    menu = build();
    button.after(menu);
    button.setAttribute('aria-expanded', 'true');
    menu.querySelector('.ex-sim-row').focus({ preventScroll: true });
    document.addEventListener('pointerdown', outside, true);
  }
  function close(refocus) {
    if (!menu) return;
    menu.remove();
    menu = null;
    button.setAttribute('aria-expanded', 'false');
    document.removeEventListener('pointerdown', outside, true);
    if (refocus) button.focus({ preventScroll: true });
  }

  X.simulate = {
    toggle: () => (menu ? close(true) : open()),
    close,
    get open() {
      return !!menu;
    },
  };
})();
