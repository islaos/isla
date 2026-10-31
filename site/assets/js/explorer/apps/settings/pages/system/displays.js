// Settings, Displays: the arrangement, each monitor's resolution, scale and refresh rate with Keep, then brightness, night light and the links (control/display/).
(function () {
  'use strict';

  const { h } = window.Isla;
  const st = window.IslaParts.st;
  const P = window.IslaParts;

  // Two invented monitors side by side, in logical pixels at 100%.
  const MONITORS = [
    { id: 'DP-2', model: 'LG 27GP850', main: true, modes: ['2560x1440', '1920x1080', '1280x720'], native: '2560x1440', rates: [60, 144, 165] },
    { id: 'HDMI-A-1', model: 'Dell P2422H', main: false, modes: ['1920x1080', '1680x1050', '1280x720'], native: '1920x1080', rates: [60, 75] },
  ];

  const defaults = () => ({
    mon: { 'DP-2': { mode: '2560x1440', scale: 1, rate: 144 }, 'HDMI-A-1': { mode: '1920x1080', scale: 1, rate: 60 } },
    kept: null,
    left: 0,
    timer: 0,
    list: null,
    bright: { 'DP-2': 74, 'HDMI-A-1': 60 },
    night: false,
    warmth: 4500,
    schedule: 'sun',
    from: '21:00',
    to: '06:30',
  });

  // Arrangement.qml: the monitors as outlined boxes at their place and size.
  function arrangement(p) {
    const boxes = MONITORS.map((m) => {
      const [w, hgt] = p.mon[m.id].mode.split('x').map(Number);
      const s = p.mon[m.id].scale;
      const box = h('div', 'st-mon' + (m.main ? ' is-main' : ''), [h('b', null, m.id), h('span', null, p.mon[m.id].mode + ', ' + p.mon[m.id].rate + ' Hz')]);
      box.style.width = Math.round(w / s / 20) + 'px';
      box.style.height = Math.round(hgt / s / 20) + 'px';
      return box;
    });
    const el = h('div', 'st-arrange', boxes);
    el.setAttribute('aria-label', 'Monitor arrangement');
    return el;
  }

  // A change goes back after 15 s unless kept (MonitorConfig, decision 8).
  function change(c, p, apply) {
    if (!p.kept) p.kept = JSON.parse(JSON.stringify(p.mon));
    apply();
    p.left = 15;
    clearInterval(p.timer);
    p.timer = c.every(() => {
      p.left -= 1;
      if (p.left <= 0) {
        clearInterval(p.timer);
        p.mon = p.kept;
        p.kept = null;
        c.toast('Display changes went back');
      }
      c.redraw();
    }, 1000);
    c.redraw();
  }

  function monitor(c, p, m) {
    const cur = p.mon[m.id];
    const open = p.list === m.id;
    const out = [st.caption(m.id + ', ' + m.model)];
    out.push(st.row({ title: 'Resolution', sub: cur.mode, trail: 'chevron_down', key: 'res-' + m.id, expanded: open, onClick: () => {
      p.list = open ? null : m.id;
      c.redraw();
    } }));
    if (open) out.push(st.pick(m.modes.map((x) => ({ id: x, title: x, trailText: x === m.native ? 'Native' : '' })), cur.mode, (it) => {
      p.list = null;
      change(c, p, () => (cur.mode = it.id));
    }));
    const scales = [[1, '100%'], [1.25, '125%'], [1.5, '150%']];
    out.push(st.row({ title: 'Scale', end: [st.seg('Scale', scales, cur.scale, (v) => change(c, p, () => (cur.scale = v)), 'scale-' + m.id)] }));
    out.push(st.row({ title: 'Refresh rate', end: [st.seg('Refresh rate', m.rates.map((r) => [r, r + ' Hz']), cur.rate, (v) => change(c, p, () => (cur.rate = v)), 'rate-' + m.id)] }));
    return out;
  }

  // KeepRow.qml: the seconds before an unkept change goes back, and Keep.
  function keepRow(c, p) {
    const waiting = !!p.kept;
    const left = waiting ? h('span', 'st-countdown', [h('b', 'st-num', String(p.left).padStart(2, '0')), ' s']) : null;
    const keep = st.pill('Keep', { small: true, primary: waiting, disabled: !waiting, key: 'keep', onClick: () => {
      clearInterval(p.timer);
      p.kept = null;
      c.toast('Display changes kept');
      c.redraw();
    } });
    const sub = waiting ? 'They go back on their own unless you keep them' : "Hyprland's own rules come back when it reloads";
    return st.row({ title: 'Changes apply for this session', sub, end: [left, keep].filter(Boolean) });
  }

  function brightness(p) {
    const rows = MONITORS.map((m) => {
      const s = st.slider({ glyph: 'monitor', label: m.id + ' brightness', value: p.bright[m.id], text: (v) => v + '%', onInput: (v) => (p.bright[m.id] = v) });
      s.lead.after(h('b', 'st-app-name', m.id));
      return s.el;
    });
    return st.group([st.caption('Brightness, per monitor over DDC/CI'), ...rows]);
  }

  // DisplayLinks.qml: Wallpaper and theme, and Turn off monitors.
  function links(c) {
    const wall = window.IslaWall && c.s.wallpaper && window.IslaWall.find(c.s.wallpaper);
    return st.group([
      st.row({ glyph: 'pictures', title: 'Wallpaper and theme', sub: wall ? wall.title + ', ' + (c.s.dark ? 'dark' : 'light') : c.s.dark ? 'Dark' : 'Light', trail: 'chevron_right', key: 'to-wall', onClick: () => c.go('wallpaper') }),
      st.row({ glyph: 'monitor_off', title: 'Turn off monitors', sub: 'Any key or the mouse wakes them', end: [st.keycap('Super+Shift+O')] }),
    ]);
  }

  window.IslaParts.stPages.displays = (c) => {
    const p = c.state('displays', defaults);
    // Leaving the section ends the countdown: an unkept change goes back.
    if (p.kept && !c.timers.length) {
      p.mon = p.kept;
      p.kept = null;
    }
    const mons = st.group([...MONITORS.flatMap((m) => monitor(c, p, m)), keepRow(c, p)]);
    return st.page([st.group(arrangement(p), 'is-arrange'), mons, brightness(p), P.stNight(c, p), links(c)]);
  };
})();
