// Settings, Bluetooth: the adapter's switch and My devices with their battery, Other devices while scanning, then the adapter's name and Trusted devices (control/bluetooth/).
(function () {
  'use strict';

  const { h } = window.Isla;
  const st = window.IslaParts.st;

  // Invented devices; `level` is the battery, null when it reports none.
  const defaults = () => ({
    on: true,
    name: 'atelier-desk',
    open: null,
    scanning: false,
    found: [],
    devices: [
      { name: 'Soundcore Life Q30', glyph: 'headphones', connected: true, level: 0.74, trusted: true },
      { name: 'MX Keys Mini', glyph: 'keyboard', connected: true, level: 0.58, trusted: true },
      { name: 'Pixel 8a', glyph: 'cellphone', connected: false, level: null, trusted: false },
    ],
    nearby: [
      { name: 'JBL Flip 6', glyph: 'speaker' },
      { name: 'Trackpad de Rui', glyph: 'mouse' },
    ],
  });

  // BatteryMark.qml: an outline filled in the success color, and the value.
  function battery(level) {
    const mark = h('span', 'st-battery', h('i'));
    mark.firstChild.style.setProperty('--level', Math.round(level * 100) + '%');
    const text = Math.round(level * 100) + '%';
    const el = h('span', 'st-battery-wrap', [mark, h('span', 'st-num', text)]);
    el.setAttribute('aria-label', 'Battery ' + text);
    return el;
  }

  function listOf(names) {
    return names.length > 1 ? names.slice(0, -1).join(', ') + ' and ' + names[names.length - 1] : names[0];
  }

  // DeviceRow.qml: open, Forget device and Connect or Disconnect.
  function deviceRow(c, p, dev) {
    const open = p.open === dev.name;
    const r = st.row({
      glyph: dev.glyph, tone: dev.connected ? 'accent' : null, title: dev.name, sub: dev.connected ? 'Connected' : 'Paired', subTone: dev.connected ? 'accent' : null,
      end: dev.level !== null && dev.connected ? [battery(dev.level)] : [], key: 'bt-' + dev.name, expanded: open,
      onClick: () => {
        p.open = open ? null : dev.name;
        c.redraw();
      },
    });
    if (!open) return [r];
    const forget = st.pill('Forget device', { small: true, onClick: () => {
      p.devices = p.devices.filter((x) => x !== dev);
      p.open = null;
      c.toast('Forgot ' + dev.name);
      c.redraw();
    } });
    const link = st.pill(dev.connected ? 'Disconnect' : 'Connect', { small: true, primary: !dev.connected, key: 'bt-link', onClick: () => {
      dev.connected = !dev.connected;
      c.redraw();
    } });
    return [r, h('div', 'st-open', h('div', 'st-buttons', [forget, link]))];
  }

  function mine(c, p) {
    const sub = (on) => (on ? 'Visible as "' + p.name + '" while this page is open' : 'Off');
    const sw = st.switchRow({ glyph: 'bluetooth', onTone: 'accent', title: 'Bluetooth', on: p.on, sub, key: 'bt', onChange: (on) => {
      p.on = on;
      p.scanning = false;
      c.redraw();
    } });
    if (!p.on) return st.group([sw, st.hint('Turn on Bluetooth to use ' + listOf(p.devices.map((x) => x.name)) + '.')]);
    const rows = p.devices.slice().sort((a, b) => b.connected - a.connected).flatMap((dev) => deviceRow(c, p, dev));
    return st.group([sw, st.caption('My devices'), ...(rows.length ? rows : [st.hint('Devices you pair show here.')])]);
  }

  // OthersGroup.qml: Scan, then a row per device in pairing mode, Pair.
  function others(c, p) {
    const scan = () => {
      p.scanning = true;
      p.found = [];
      c.redraw();
      p.nearby.forEach((dev, i) => c.later(() => {
        p.found.push(dev);
        c.redraw();
      }, 900 + i * 1100));
      c.later(() => {
        p.scanning = false;
        c.redraw();
      }, 30000);
    };
    const trail = p.scanning ? h('span', 'st-scanning', [h('i', 'st-loading'), 'Scanning']) : st.pill('Scan', { small: true, glyph: 'refresh', key: 'bt-scan', onClick: scan });
    const rows = p.found.filter((dev) => !p.devices.some((x) => x.name === dev.name)).map((dev) => st.row({
      glyph: dev.glyph, title: dev.name, sub: 'Not paired', trailText: 'Pair', key: 'bt-pair-' + dev.name,
      onClick: () => {
        p.devices.push({ name: dev.name, glyph: dev.glyph, connected: true, level: 0.91, trusted: false });
        c.toast('Paired with ' + dev.name);
        c.redraw();
      },
    }));
    return st.group([st.caption('Other devices', trail), ...(rows.length || p.scanning ? rows : [st.hint('Scan to find devices in pairing mode.')])]);
  }

  // AdapterMore.qml: the name other devices see, and Trusted per device.
  function adapter(c, p) {
    const field = st.field({ glyph: 'bluetooth', label: 'Bluetooth name', value: p.name, key: 'bt-name', onEnter: (v) => {
      p.name = v || 'atelier-desk';
      c.toast('Visible as "' + p.name + '"');
      c.redraw();
    } });
    const trusted = p.devices.map((dev) => st.switchRow({ glyph: dev.glyph, title: dev.name, on: dev.trusted, sub: (on) => (on ? 'Connects without asking' : 'Asks before it connects'), onChange: (on) => (dev.trusted = on) }));
    return st.group([st.caption('Name'), h('div', 'st-pad', field.el), st.caption('Trusted devices'), ...(trusted.length ? trusted : [st.hint('Devices you pair show here.')])]);
  }

  window.IslaParts.stPages.bluetooth = (c) => {
    const p = c.state('bluetooth', defaults);
    // A scan ends with the section (its timers do).
    if (!c.timers.length) p.scanning = false;
    return st.page([mine(c, p), p.on ? others(c, p) : null, adapter(c, p)]);
  };
})();
