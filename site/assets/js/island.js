/*
 * Isla, recreated for the web.
 *
 * The shape and its states follow Isla's QML views: the same damped
 * spring solved in closed form against the real frame time, the same
 * response and damping pairs for growing and tucking back in, and the same
 * reveal (outgoing content blurs out fast, incoming content waits, then
 * sharpens from a slight shrink). Classic script on purpose so the page
 * opens from file://.
 */
(function () {
  'use strict';

  const G = {
    wifi: '\u{F05A9}', volume_high: '\u{F057E}', volume_medium: '\u{F0580}', volume_low: '\u{F057F}',
    volume_off: '\u{F0581}', bluetooth: '\u{F00AF}', bluetooth_connect: '\u{F00B1}', magnify: '\u{F0349}',
    cog: '\u{F0493}', power: '\u{F0425}', enter: '\u{F0311}', tray: '\u{F01D8}', play: '\u{F040A}',
    pause: '\u{F03E4}', next: '\u{F04AD}', previous: '\u{F04AE}', music: '\u{F075A}', note: '\u{F0387}',
    bell: '\u{F009A}', bell_outline: '\u{F009C}', close: '\u{F0156}', cloudy: '\u{F0590}',
    partly_cloudy: '\u{F0595}', shuffle: '\u{F049D}', repeat: '\u{F0456}', heart: '\u{F02D1}',
    heart_outline: '\u{F02D5}', playlist: '\u{F0CB8}', speaker: '\u{F04C3}', monitor: '\u{F0379}',
    menu: '\u{F035C}', send: '\u{F048A}', emoticon: '\u{F01F2}', paperclip: '\u{F03E2}',
    microphone: '\u{F036C}', check_all: '\u{F012D}', calendar: '\u{F00ED}',
    message: '\u{F0369}', spotify: '\u{F04C7}', whatsapp: '\u{F05A3}', group: '\u{F0849}', plus: '\u{F0415}',
    window: '\u{F10AC}', console: '\u{F018D}', folder: '\u{F024B}', chrome: '\u{F02AF}',
    document: '\u{F0219}', palette: '\u{F03D8}', chart: '\u{F012A}', slack: '\u{F04B1}',
    tools: '\u{F1323}', package: '\u{F03D6}', nix: '\u{F1105}', snowflake: '\u{F0717}',
    tray_full: '\u{F1296}', up: '\u{F005D}', down: '\u{F0045}', check: '\u{F012C}',
    keyboard: '\u{F030C}', chevron_left: '\u{F0141}', chevron_right: '\u{F0142}', radio: '\u{F09DE}',
    collapse: '\u{F084C}', video: '\u{F0567}', dots: '\u{F01D9}', chat_plus: '\u{F1412}',
    chevron_down: '\u{F0140}',
    // Isla Files (files/FileIcons.qml): file kinds, places and actions.
    f_image: '\u{F021F}', f_video: '\u{F022B}', f_audio: '\u{F0223}', f_pdf: '\u{F0226}', f_text: '\u{F09EE}',
    f_archive: '\u{F05C4}', f_doc: '\u{F022C}', f_sheet: '\u{F021B}', f_other: '\u{F0214}',
    home: '\u{F02DC}', recent: '\u{F0150}', desktop: '\u{F07C0}', downloads: '\u{F01DA}', pictures: '\u{F02E9}',
    screenshots: '\u{F0E51}', videos: '\u{F0FCE}', trash: '\u{F0A7A}', usb: '\u{F129E}', drive: '\u{F02CA}',
    scanner: '\u{F06AB}', back: '\u{F004D}', forward: '\u{F0054}', list: '\u{F0572}', grid: '\u{F0570}',
    copy: '\u{F018F}', rename: '\u{F03EB}', open: '\u{F03CC}', link: '\u{F0339}', eject: '\u{F01EA}',
    printer: '\u{F042A}', filter: '\u{F0236}', folder_open: '\u{F0770}', minus: '\u{F0374}', move: '\u{F0252}',
    eye: '\u{F0208}',
  };

  // The Isla icon theme's app tiles, next to this script.
  const ICONS = new URL('../img/icons/', (document.currentScript && document.currentScript.src) || location.href).href;
  function appIcon(name, size) {
    const img = document.createElement('img');
    img.className = 'i-appicon';
    img.src = ICONS + name + '.svg';
    img.alt = '';
    img.width = img.height = size || 22;
    img.decoding = 'async';
    return img;
  }
  // IslaState.apps: the island's own apps, buttons in the hover panel.
  const ISLA_APPS = [
    { id: 'whatsapp', name: 'WhatsApp', shortcut: 'Super+W' },
    { id: 'spotify', name: 'Spotify', shortcut: 'Super+S' },
    { id: 'files', name: 'Files', shortcut: 'Super+E' },
  ];

  const reducedQuery = window.matchMedia('(prefers-reduced-motion: reduce)');
  const reduced = () => reducedQuery.matches;

  /* ---------------------------------------------------------------- spring */

  // SwiftUI's spring(response:dampingFraction:), solved in closed form so the
  // curve is identical at any refresh rate. Mirrors components/Spring.qml.
  class Spring {
    constructor(value, response, damping, epsilon) {
      this.value = value;
      this.target = value;
      this.velocity = 0;
      this.response = response;
      this.damping = damping;
      this.epsilon = epsilon === undefined ? 0.04 : epsilon;
      this.moving = false;
    }

    set(target) {
      this.target = target;
      if (reduced()) {
        this.snap();
        return;
      }
      if (target !== this.value) this.moving = true;
    }

    snap() {
      this.value = this.target;
      this.velocity = 0;
      this.moving = false;
    }

    step(dt) {
      if (!this.moving) return;
      const d0 = this.value - this.target;
      const v0 = this.velocity;
      const w0 = (2 * Math.PI) / Math.max(this.response, 0.01);
      const z = this.damping;
      let d, v;
      if (z < 1) {
        const a = z * w0;
        const wd = w0 * Math.sqrt(1 - z * z);
        const b = (v0 + a * d0) / wd;
        const e = Math.exp(-a * dt);
        const c = Math.cos(wd * dt);
        const s = Math.sin(wd * dt);
        d = e * (d0 * c + b * s);
        v = e * ((b * wd - a * d0) * c - (a * b + d0 * wd) * s);
      } else {
        const k = v0 + w0 * d0;
        const e = Math.exp(-w0 * dt);
        d = (d0 + k * dt) * e;
        v = (k - w0 * (d0 + k * dt)) * e;
      }
      if (Math.abs(d) < this.epsilon && Math.abs(v) < this.epsilon * 20) {
        this.snap();
        return;
      }
      this.velocity = v;
      this.value = this.target + d;
    }
  }

  // One requestAnimationFrame loop for every island on the page. A stalled
  // frame (tab in background) must not fling a spring, so dt caps at 1/30 s.
  const Ticker = {
    jobs: new Set(),
    last: 0,
    running: false,
    add(job) {
      this.jobs.add(job);
      if (!this.running) {
        this.running = true;
        this.last = performance.now();
        requestAnimationFrame((t) => this.frame(t));
      }
    },
    frame(now) {
      const dt = Math.min((now - this.last) / 1000, 1 / 30);
      this.last = now;
      for (const job of Array.from(this.jobs)) {
        if (job(dt) === false) this.jobs.delete(job);
      }
      if (this.jobs.size) requestAnimationFrame((t) => this.frame(t));
      else this.running = false;
    },
  };

  /* --------------------------------------------------------------- palette */

  function hexToRgb(hex) {
    const n = parseInt(hex.replace('#', ''), 16);
    return [(n >> 16) & 255, (n >> 8) & 255, n & 255];
  }
  function luminance(rgb) {
    const lin = (c) => {
      const v = c / 255;
      return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
    };
    return 0.2126 * lin(rgb[0]) + 0.7152 * lin(rgb[1]) + 0.0722 * lin(rgb[2]);
  }
  function rgbToHsl([r, g, b]) {
    r /= 255; g /= 255; b /= 255;
    const max = Math.max(r, g, b), min = Math.min(r, g, b);
    let h = 0, s = 0;
    const l = (max + min) / 2;
    if (max !== min) {
      const d = max - min;
      s = l > 0.5 ? d / (2 - max - min) : d / (max + min);
      if (max === r) h = (g - b) / d + (g < b ? 6 : 0);
      else if (max === g) h = (b - r) / d + 2;
      else h = (r - g) / d + 4;
      h /= 6;
    }
    return [h, s, l];
  }
  function hslToRgb([h, s, l]) {
    if (s === 0) return [l * 255, l * 255, l * 255].map(Math.round);
    const q = l < 0.5 ? l * (1 + s) : l + s - l * s;
    const p = 2 * l - q;
    const f = (t) => {
      if (t < 0) t += 1;
      if (t > 1) t -= 1;
      if (t < 1 / 6) return p + (q - p) * 6 * t;
      if (t < 1 / 2) return q;
      if (t < 2 / 3) return p + (q - p) * (2 / 3 - t) * 6;
      return p;
    };
    return [f(h + 1 / 3), f(h), f(h - 1 / 3)].map((v) => Math.round(v * 255));
  }
  const toHex = (rgb) => '#' + rgb.map((v) => v.toString(16).padStart(2, '0')).join('');

  // Theme.qml legible(): lighten until the accent holds 4.5:1 against black.
  function legible(hex) {
    let rgb = hexToRgb(hex);
    for (let i = 0; i < 12 && luminance(rgb) < 0.18; i++) {
      const [h, s, l] = rgbToHsl(rgb);
      rgb = hslToRgb([h, s, Math.min(1, l + 0.06)]);
    }
    return toHex(rgb);
  }

  function applyPalette(primary, root) {
    const target = root || document.documentElement;
    const accent = legible(primary);
    const [r, g, b] = hexToRgb(accent);
    target.style.setProperty('--accent', accent);
    target.style.setProperty('--accent-rgb', `${r}, ${g}, ${b}`);
    target.style.setProperty('--on-accent', luminance([r, g, b]) > 0.42 ? '#000000' : '#ffffff');
    return accent;
  }

  /* ------------------------------------------------------------------- dom */

  function h(tag, cls, children) {
    const node = document.createElement(tag);
    if (cls) node.className = cls;
    if (children !== undefined) {
      for (const c of [].concat(children)) {
        if (c === null || c === undefined || c === false) continue;
        node.append(c instanceof Node ? c : document.createTextNode(String(c)));
      }
    }
    return node;
  }
  function glyph(name, cls) {
    const node = h('span', 'ig' + (cls ? ' ' + cls : ''), G[name]);
    node.setAttribute('aria-hidden', 'true');
    return node;
  }
  // Reveal wrapper: `delay` staggers siblings, like Reveal.qml.
  function rv(node, delay, from) {
    node.classList.add('rv');
    node.style.setProperty('--d', (delay || 0) + 'ms');
    if (from) node.style.setProperty('--from', from);
    return node;
  }
  function art(tone, size, radius, icon) {
    const node = h('span', 'i-art', glyph(icon || 'note'));
    node.style.setProperty('--tone', tone || '#3d5a2a');
    node.style.width = node.style.height = size + 'px';
    node.style.borderRadius = radius + 'px';
    node.style.fontSize = Math.round(size * 0.42) + 'px';
    return node;
  }
  function waveform() {
    const w = h('span', 'i-wave');
    for (let i = 0; i < 4; i++) w.append(h('i'));
    w.setAttribute('aria-hidden', 'true');
    return w;
  }

  /* --------------------------------------------------------- workspace strip */

  // WorkspaceStrip.qml: 20 px cells, an accent lens that springs between them.
  function workspaceStrip(opts) {
    const cell = 20, gap = 1;
    const root = h('span', 'i-ws');
    const lens = h('span', 'i-ws-lens');
    const buttons = [];
    root.append(lens);
    opts.items.forEach((item, i) => {
      const tag = opts.onPick ? 'button' : 'span';
      const b = h(tag, 'i-ws-cell', item.label);
      if (opts.onPick) {
        b.type = 'button';
        b.setAttribute('aria-label', item.title || 'Workspace ' + item.label);
        b.addEventListener('click', (e) => {
          e.stopPropagation();
          opts.onPick(i);
        });
      }
      buttons.push(b);
      root.append(b);
    });
    root.style.width = opts.items.length * (cell + gap) - gap + 'px';
    const spring = new Spring((opts.active || 0) * (cell + gap), 0.3, 0.82, 0.05);
    const paint = () => {
      lens.style.transform = `translateX(${spring.value}px)`;
    };
    paint();
    const mark = (i) => {
      buttons.forEach((b, j) => {
        b.classList.toggle('is-active', j === i);
        if (opts.onPick) {
          if (j === i) b.setAttribute('aria-current', 'true');
          else b.removeAttribute('aria-current');
        }
      });
    };
    mark(opts.active || 0);
    root.setActive = (i) => {
      mark(i);
      spring.set(i * (cell + gap));
      if (!spring.moving) {
        paint();
        return;
      }
      Ticker.add((dt) => {
        spring.step(dt);
        paint();
        return spring.moving;
      });
    };
    return root;
  }

  /* ------------------------------------------------------------------ views */

  const DEFAULT_TRACK = { title: 'Let It Happen', artist: 'Tame Impala', tone: '#4a5a2c', pos: 75, len: 467 };
  const fmt = (s) => Math.floor(s / 60) + ':' + String(Math.floor(s % 60)).padStart(2, '0');

  const Views = {};

  // CompactView.qml: workspaces left, status glyphs and a bold clock right,
  // album art and a waveform sliding in while music plays. `minimal` is the
  // Super+I pill: only the clock, and the media slots around it.
  Views.compact = (d) => {
    const artSlot = h('span', 'i-slot i-slot-art', art(d.track ? d.track.tone : DEFAULT_TRACK.tone, 20, 6));
    const clock = h('span', 'i-c-clock', d.time || '21:59');
    const waveSlot = h('span', 'i-slot i-slot-wave', waveform());
    let strip = null;
    let row;
    if (d.minimal) {
      row = rv(h('div', 'i-compact i-compact-minimal', [artSlot, clock, waveSlot]), 120, '0.9');
    } else {
      const left = h('span', 'i-c-left', artSlot);
      strip = workspaceStrip({
        items: d.workspaces || [1, 2, 3, 4].map((n) => ({ label: n })),
        active: d.active || 0,
        onPick: d.onPick,
      });
      left.append(strip);
      const status = h('span', 'i-c-status', [
        glyph('wifi'),
        glyph('volume_high'),
        glyph('bluetooth_connect', 'i-accent'),
        glyph('tray', 'i-faint'),
      ]);
      const right = h('span', 'i-c-right', [status, clock, waveSlot]);
      row = rv(h('div', 'i-compact', [left, h('span', 'i-c-middle'), right]), 120, '0.9');
    }
    row.classList.toggle('has-media', !!d.music);
    const view = h('div', 'i-view-inner', row);
    return {
      el: view,
      h: 32,
      w: 'auto',
      radius: 16,
      strip,
      row,
      media: !!d.music,
      setMusic(on) {
        this.media = on;
        row.classList.toggle('has-media', on);
      },
    };
  };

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

  function mediaCard(track, delay) {
    const t = track || DEFAULT_TRACK;
    const bar = h('span', 'i-bar', h('span', 'i-bar-fill'));
    bar.firstChild.style.width = (t.pos / t.len) * 100 + '%';
    return rv(
      h('div', 'i-media', [
        h('div', 'i-media-top', [
          art(t.tone, 56, 12),
          h('div', 'i-media-text', [h('b', null, t.title), h('span', null, t.artist)]),
          h('div', 'i-transport', [
            glyph('previous'),
            h('span', 'i-circle i-circle-sm', glyph('pause')),
            glyph('next'),
          ]),
        ]),
        h('div', 'i-media-progress', [h('span', null, fmt(t.pos)), bar, h('span', null, fmt(t.len))]),
      ]),
      delay,
      '0.97'
    );
  }

  // ExpandedView.qml: 420 wide, radius 34, inset sections concentric with
  // the pill: header, media, the island's own apps, tray, notification
  // history. With `menus`, the tray apps are buttons and their menus
  // (TrayMenu.qml) take the history's place: rows of 34 px in an inset
  // card, hairline separators, a trailing check for toggles, submenus as a
  // drill-in with a back row.
  Views.expanded = (d) => {
    const header = rv(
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
    const menus = d.menus || {};
    const TRAY = [
      { id: 'slack', name: 'Slack', cls: 'i-tray-slack' },
      { id: 'spotify', name: 'Spotify', cls: 'i-tray-spotify' },
      { id: 'package', name: 'Updates', cls: 'i-faint' },
    ];
    const trayButtons = {};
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
        const toggle = (e) => {
          e.preventDefault();
          e.stopPropagation();
          if (api.menuApp === app.id) api.closeMenu();
          else api.openMenu(app.id, e.detail === 0);
        };
        b.addEventListener('click', toggle);
        b.addEventListener('contextmenu', toggle);
        trayButtons[app.id] = b;
        return b;
      })
    );
    const tray = rv(
      h('div', 'i-tray', [apps, h('span', 'i-tray-sys', [glyph('collapse'), glyph('cog'), glyph('power')])]),
      140,
      '0.97'
    );
    const history = rv(
      h('div', 'i-history', [h('span', null, d.history || 'No notifications'), glyph('bell')]),
      180,
      '0.97'
    );
    // One pill per island app sharing the row; hovering one lifts its name
    // to show the keybind under it. With `onApp` they are buttons.
    const islaApps = rv(
      h(
        'div',
        'i-apps',
        ISLA_APPS.map((app) => {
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
        })
      ),
      155,
      '0.97'
    );
    const menuHost = h('div', 'i-menu-host');
    const children = [header];
    if (d.music !== false) children.push(mediaCard(d.track, 100));
    children.push(islaApps, tray, history, menuHost);
    const el = h('div', 'i-view-inner i-expanded', children);

    const emit = (type, detail) => d.onMenu && d.onMenu(Object.assign({ type, app: api.menuApp }, detail));
    const row = (opts) => {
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
    };
    const render = (focus) => {
      const entries = api.stack.length ? api.stack[api.stack.length - 1].children : menus[api.menuApp];
      const card = h('div', 'i-menu');
      card.setAttribute('role', 'menu');
      card.setAttribute('aria-label', api.stack.length ? api.stack[api.stack.length - 1].label : TRAY.find((a) => a.id === api.menuApp).name);
      if (api.stack.length)
        card.append(row({ lead: 'chevron_left', label: api.stack[api.stack.length - 1].label, bold: true, run: (focus) => api.back(focus) }));
      for (const entry of entries) {
        if (entry.sep) {
          card.append(h('span', 'i-m-sep'));
          continue;
        }
        const role = entry.radio ? 'menuitemradio' : entry.check !== undefined ? 'menuitemcheckbox' : 'menuitem';
        const on = entry.radio ? entry.on : entry.check;
        card.append(
          row({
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
          })
        );
      }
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
      menuHost.replaceChildren(card);
      // Enter like Reveal.qml: from a slight shrink and blur, after 40 ms.
      rv(card, 40, '0.97');
      card.classList.add('is-entering');
      void card.offsetWidth;
      card.classList.remove('is-entering');
      if (focus) card.querySelector('.i-m-row').focus({ preventScroll: true });
      if (api.onResize) api.onResize();
    };

    const api = {
      el,
      w: 420,
      radius: 34,
      onResize: null,
      menuApp: null,
      stack: [],
      openMenu(app, focus) {
        api.menuApp = app;
        api.stack = [];
        el.classList.add('has-menu');
        Object.entries(trayButtons).forEach(([id, b]) => b.setAttribute('aria-expanded', id === app ? 'true' : 'false'));
        render(focus);
        emit('open');
      },
      closeMenu(focus) {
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
      },
      // Esc and the back row: one level up, or away at the top level.
      back(focus) {
        if (api.stack.length) {
          const left = api.stack.pop();
          render(focus);
          emit('back', { entry: left });
        } else api.closeMenu(focus);
      },
    };
    return api;
  };

  // VolumeOsdView.qml: 300 by 40, the fill chases the level on its own spring.
  Views.volume = (d) => {
    const fill = h('span', 'i-bar-fill');
    const value = h('b', 'i-osd-value', '');
    const icon = glyph('volume_high');
    const row = rv(h('div', 'i-osd', [icon, h('span', 'i-bar i-bar-osd', fill), value]), 70, '0.92');
    const spring = new Spring(d.level === undefined ? 0.4 : d.level, 0.32, 0.86, 0.002);
    const paint = () => {
      fill.style.width = Math.max(0, Math.min(1, spring.value)) * 100 + '%';
      value.textContent = Math.round(spring.target * 100) + '%';
      icon.textContent = spring.target < 0.34 ? G.volume_low : spring.target < 0.67 ? G.volume_medium : G.volume_high;
    };
    paint();
    return {
      el: h('div', 'i-view-inner', row),
      w: 300,
      h: 40,
      radius: 20,
      setLevel(level) {
        spring.set(level);
        paint();
        Ticker.add((dt) => {
          spring.step(dt);
          paint();
          return spring.moving;
        });
      },
    };
  };

  // LayoutOsdView.qml: Super+Space, a keyboard glyph, the layout code in the
  // accent and its full name; at least 220 wide, 40 tall.
  Views.layout = (d) => {
    const code = h('b', 'i-kb-code', d.code || 'US');
    const name = h('span', 'i-kb-name', d.name || 'English (US)');
    const row = rv(h('div', 'i-kb', [glyph('keyboard'), code, name]), 60, '0.92');
    const view = {
      el: h('div', 'i-view-inner', row),
      w: 'fit',
      minW: 220,
      pad: 32,
      h: 40,
      radius: 20,
      onResize: null,
      setLayout(c, n) {
        code.textContent = c;
        name.textContent = n;
        if (view.onResize) view.onResize();
      },
    };
    return view;
  };

  // TrackPeekView.qml: 360 by 56, title, artist and a waveform.
  Views.peek = (d) => {
    const t = d.track || DEFAULT_TRACK;
    const row = rv(
      h('div', 'i-peek', [
        art(t.tone, 36, 10),
        h('div', 'i-peek-text', [h('b', null, t.title), h('span', null, t.artist)]),
        waveform(),
      ]),
      80,
      '0.94'
    );
    return { el: h('div', 'i-view-inner', row), w: 360, h: 56, radius: 26 };
  };

  // NotificationView.qml: a Live Activity banner, 440 wide, radius 30.
  Views.notification = (d) => {
    const n = d.notification || {};
    const meta = h('span', 'i-n-meta');
    if (n.waiting) meta.append(h('span', 'i-n-badge', '+' + n.waiting));
    meta.append(h('span', 'i-n-now', n.when || 'now'));
    const actions = (n.actions || []).map((label, i) => {
      const b = h(d.interactive ? 'button' : 'span', 'i-n-action', label);
      if (d.interactive) {
        b.type = 'button';
        b.addEventListener('click', (e) => {
          e.stopPropagation();
          if (d.onAction) d.onAction(label, i);
        });
      }
      return b;
    });
    const body = h('div', 'i-notification', [
      rv(h('span', 'i-n-pic' + (n.picture ? ' is-picture' : ''), n.picture || glyph(n.icon || 'bell')), 60, '0.9'),
      h('div', 'i-n-text', [
        rv(h('div', 'i-n-head', [h('b', null, n.summary || ''), meta]), 90),
        rv(h('p', 'i-n-body', n.body || ''), 120),
        actions.length ? rv(h('div', 'i-n-actions', actions), 160) : null,
      ]),
    ]);
    body.querySelector('.i-n-pic').style.setProperty('--tone', n.tone || 'var(--accent)');
    return { el: h('div', 'i-view-inner', body), w: 440, radius: 30 };
  };

  // LauncherView.qml: 580 wide, radius 28, 56 px search, 46 px rows. With
  // nothing typed only open apps are listed, so it doubles as a switcher.
  Views.launcher = (d) => {
    const apps = d.apps || [];
    const input = h('input', 'i-l-input');
    input.type = 'text';
    input.placeholder = d.placeholder || 'Search apps';
    input.setAttribute('aria-label', d.label || 'Search apps');
    input.autocomplete = 'off';
    input.spellcheck = false;
    if (!d.interactive) {
      input.tabIndex = -1;
      input.readOnly = true;
    }
    const search = rv(h('div', 'i-l-search', [glyph('magnify', 'i-dim'), input]), 60, '0.98');
    const list = h('div', 'i-l-list');
    list.setAttribute('role', 'listbox');
    const highlight = h('span', 'i-l-highlight');
    const empty = h('p', 'i-l-empty');
    const listWrap = rv(h('div', 'i-l-listwrap', [highlight, list, empty]), 90, '0.98');
    const view = h('div', 'i-view-inner i-launcher', [search, listWrap]);
    const sel = new Spring(0, 0.3, 0.82, 0.05);
    const state = { results: [], selected: 0, query: '' };
    let onResize = null;

    const paintSel = () => {
      highlight.style.transform = `translateY(${sel.value}px)`;
    };
    const search_ = (q) => {
      const query = q.trim().toLowerCase();
      if (!query) return apps.filter((a) => a.open);
      return apps
        .filter((a) => (a.name + ' ' + (a.comment || '')).toLowerCase().includes(query))
        .sort((a, b) => {
          const pa = a.name.toLowerCase().startsWith(query) ? 0 : 1;
          const pb = b.name.toLowerCase().startsWith(query) ? 0 : 1;
          return pa - pb || (b.open ? 1 : 0) - (a.open ? 1 : 0);
        });
    };
    const select = (i, instant) => {
      state.selected = i;
      sel.set(i * 46);
      if (instant) sel.snap();
      Array.from(list.children).forEach((row, j) => {
        row.classList.toggle('is-current', j === i);
        row.setAttribute('aria-selected', j === i ? 'true' : 'false');
      });
      if (sel.moving) {
        Ticker.add((dt) => {
          sel.step(dt);
          paintSel();
          return sel.moving;
        });
      } else paintSel();
    };
    const render = () => {
      state.results = search_(state.query).slice(0, d.maxRows || 6);
      list.replaceChildren(
        ...state.results.map((app, i) => {
          const row = h('div', 'i-l-row' + (app.open ? ' is-open' : ''), [
            h('span', 'i-l-dot'),
            h('span', 'i-l-icon', glyph(app.icon || 'window')),
            h('b', null, app.name),
            app.comment ? h('span', 'i-l-comment', app.comment) : null,
            h('span', 'i-l-action', [app.open ? d.switchLabel || 'Switch to window' : d.openLabel || 'Open', glyph('enter')]),
          ]);
          row.setAttribute('role', 'option');
          row.querySelector('.i-l-icon').style.setProperty('--tone', app.tone || '#333');
          if (d.interactive) {
            row.addEventListener('mouseenter', () => select(i));
            row.addEventListener('click', (e) => {
              e.stopPropagation();
              select(i);
              api.pick();
            });
          }
          return row;
        })
      );
      const q = state.query.trim();
      empty.textContent = q && !state.results.length ? `No apps match “${q}”` : '';
      view.classList.toggle('is-empty', !!(q && !state.results.length));
      view.classList.toggle('has-rows', state.results.length > 0);
      select(Math.min(state.selected, Math.max(0, state.results.length - 1)), true);
      if (onResize) onResize();
    };

    const api = {
      el: view,
      w: 580,
      radius: 28,
      input,
      setQuery(q) {
        state.query = q;
        input.value = q;
        state.selected = 0;
        render();
      },
      move(delta) {
        if (!state.results.length) return;
        select((state.selected + delta + state.results.length) % state.results.length);
      },
      select,
      pick() {
        const app = state.results[state.selected];
        if (app && d.onPick) d.onPick(app);
      },
      set onResize(fn) {
        onResize = fn;
      },
    };

    if (d.interactive) {
      input.addEventListener('input', () => {
        state.query = input.value;
        state.selected = 0;
        render();
      });
      input.addEventListener('keydown', (e) => {
        if (e.key === 'ArrowDown' || (e.key === 'Tab' && !e.shiftKey)) {
          e.preventDefault();
          api.move(1);
        } else if (e.key === 'ArrowUp' || (e.key === 'Tab' && e.shiftKey)) {
          e.preventDefault();
          api.move(-1);
        } else if (e.key === 'Enter') {
          e.preventDefault();
          api.pick();
        } else if (e.key === 'Escape') {
          e.preventDefault();
          if (d.onDismiss) d.onDismiss();
        }
      });
    }
    state.query = d.query || '';
    input.value = state.query;
    render();
    return api;
  };

  // whatsapp/WhatsAppView.qml: the pill itself grows into a 900 by 620
  // panel (radius 28) holding WhatsApp Web, inset 10 px, restyled by
  // whatsapp/isla.css and isla.js: the chat list is a rounded card that
  // folds away (Ctrl+B), the conversation header then carries the four
  // most recent other chats, and Ctrl+K opens a switcher sheet.
  Views.whatsapp = (d) => {
    const chats = d.chats || [];
    const state = { current: d.current || 0, folded: !!d.folded, sheet: false, query: '', active: 0, matches: [] };
    const emit = (type, detail) => d.onEvent && d.onEvent(Object.assign({ type }, detail));

    const avatar = (chat, size) => {
      const a = h('span', 'wa-avatar', chat.initials);
      a.style.setProperty('--tone', chat.tone);
      a.style.setProperty('--size', size + 'px');
      a.setAttribute('aria-hidden', 'true');
      return a;
    };
    const badge = (chat) => (chat.unread ? h('span', 'wa-badge' + (chat.muted ? ' is-muted' : ''), String(chat.unread)) : null);
    const button = (cls, children, label, run) => {
      const b = h('button', cls, children);
      b.type = 'button';
      if (label) b.setAttribute('aria-label', label);
      b.addEventListener('click', (e) => {
        e.stopPropagation();
        run();
      });
      return b;
    };
    const chatRow = (chat, i, cls) =>
      h(cls || 'span', 'wa-row', [
        avatar(chat, 48),
        h('span', 'wa-row-text', [
          h('span', 'wa-row-top', [h('b', null, chat.name), h('span', 'wa-time' + (chat.unread && !chat.muted ? ' is-unread' : ''), chat.time)]),
          h('span', 'wa-row-bottom', [h('span', 'wa-preview', chat.preview), badge(chat)]),
        ]),
      ]);

    // The chat list card.
    const rows = h('div', 'wa-rows');
    const list = h('aside', 'wa-list', [
      h('div', 'wa-lhead', [
        h('span', 'wa-search', [glyph('magnify'), h('span', null, 'Search or start a new chat')]),
        h('span', 'wa-hbtn', glyph('chat_plus')),
        h('span', 'wa-hbtn', glyph('dots')),
      ]),
      h('div', 'wa-chips', ['All', 'Unread', 'Favorites', 'Groups'].map((c, i) => h('span', 'wa-chip' + (i === 0 ? ' is-on' : ''), c))),
      rows,
    ]);
    list.setAttribute('aria-label', 'Chats');

    // The conversation.
    const toggleBadge = h('span', 'wa-badge wa-toggle-badge');
    // isla.js draws this one as an outline SVG, not a font glyph.
    const sidebar = h('span', 'wa-sidebar-icon');
    sidebar.innerHTML =
      '<svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="3.5" y="5" width="17" height="14" rx="3.5"/><path d="M9.5 5v14"/></svg>';
    const toggle = button('wa-toggle', [sidebar, toggleBadge], '', () => api.fold(!state.folded));
    const headAvatar = h('span', 'wa-head-avatar');
    const headName = h('b');
    const headSub = h('span');
    const recents = h('div', 'wa-recents');
    const head = h('header', 'wa-chead', [
      toggle,
      headAvatar,
      h('span', 'wa-who', [headName, headSub]),
      recents,
      h('span', 'wa-actions', [
        h('span', 'wa-call', [glyph('video'), glyph('chevron_down', 'wa-call-more')]),
        glyph('magnify'),
        glyph('dots'),
      ]),
    ]);
    const thread = h('div', 'wa-thread');
    // With `onAttach`, the + opens the island's file picker (files/PickerTray).
    let attach = glyph('plus');
    if (d.onAttach) {
      attach = button('wa-attach', glyph('plus'), 'Attach files', () => d.onAttach());
      attach.setAttribute('aria-expanded', 'false');
    }
    const compose = h('div', 'wa-compose', [
      h('span', 'wa-input', [attach, glyph('emoticon'), h('span', null, 'Type a message')]),
      h('span', 'wa-mic', glyph('microphone')),
    ]);
    const chat = h('section', 'wa-chat', [head, thread, compose]);

    // The Ctrl+K switcher sheet, over the dimmed panel.
    const input = h('input', 'wa-sheet-input');
    input.type = 'text';
    input.placeholder = 'Search name or number';
    input.setAttribute('aria-label', 'Switch to a chat');
    input.setAttribute('autocomplete', 'off');
    input.setAttribute('role', 'combobox');
    input.setAttribute('aria-expanded', 'true');
    const sheetRows = h('div', 'wa-sheet-rows');
    sheetRows.setAttribute('role', 'listbox');
    sheetRows.id = 'wa-sheet-rows-' + Math.random().toString(36).slice(2, 8);
    input.setAttribute('aria-controls', sheetRows.id);
    const sheet = h('div', 'wa-sheet', [
      h('div', 'wa-sheet-search', [glyph('magnify'), input]),
      sheetRows,
      h('div', 'wa-sheet-foot', [h('span', null, '\u2191 \u2193 move'), h('span', null, 'Enter open'), h('span', null, 'Esc close')]),
    ]);
    const back = h('div', 'wa-sheet-back', sheet);
    back.addEventListener('click', (e) => {
      e.stopPropagation();
      if (e.target === back) api.closeSwitcher();
    });

    const page = rv(h('div', 'wa-page', [list, chat, back]), 60, '0.97');
    const el = h('div', 'i-view-inner i-wa', page);

    const renderList = () => {
      rows.replaceChildren(
        ...chats.map((c, i) => {
          const b = button('wa-row-btn' + (i === state.current ? ' is-current' : ''), chatRow(c, i), c.name, () => api.openChat(i));
          if (i === state.current) b.setAttribute('aria-current', 'true');
          return b;
        })
      );
    };
    const renderHeader = () => {
      const c = chats[state.current];
      headAvatar.replaceChildren(avatar(c, 40));
      headName.textContent = c.name;
      headSub.textContent = c.sub || '';
      const total = chats.reduce((n, o, i) => n + (i !== state.current && !o.muted ? o.unread || 0 : 0), 0);
      toggleBadge.textContent = state.folded && total ? String(total) : '';
      toggleBadge.hidden = !(state.folded && total);
      const label = state.folded ? 'Show chat list (Ctrl+B)' : 'Hide chat list (Ctrl+B)';
      toggle.setAttribute('aria-label', label);
      toggle.title = label;
      toggle.setAttribute('aria-pressed', state.folded ? 'true' : 'false');
      recents.replaceChildren(
        ...chats
          .map((o, i) => [o, i])
          .filter(([, i]) => i !== state.current)
          .slice(0, 4)
          .map(([o, i]) => button('wa-recent', [avatar(o, 32), badge(o)], o.name + (o.unread ? `, ${o.unread} unread` : ''), () => api.openChat(i)))
      );
    };
    const renderThread = () => {
      const c = chats[state.current];
      thread.replaceChildren(
        h('span', 'wa-day', 'Today'),
        ...(c.thread || []).map((m) =>
          h('div', 'wa-msg ' + (m.out ? 'out' : 'in') + (m.media ? ' has-media' : ''), [
            m.from ? h('b', 'wa-from', m.from) : null,
            m.media ? h('span', 'wa-media wa-media-' + Math.min(m.media.length, 4), m.media.slice(0, 4).map((make, i) => {
              const cell = h('span', 'wa-media-cell', make());
              if (i === 3 && m.media.length > 4) cell.append(h('span', 'wa-media-more', '+' + (m.media.length - 4)));
              return cell;
            })) : null,
            m.text ? h('span', 'wa-text', m.text) : null,
            h('span', 'wa-meta', [m.time, m.out ? glyph('check_all', 'wa-read') : null]),
          ])
        )
      );
      thread.scrollTop = thread.scrollHeight;
    };
    const renderSheet = () => {
      const q = state.query.trim().toLowerCase();
      state.matches = chats.map((c, i) => i).filter((i) => !q || chats[i].name.toLowerCase().includes(q));
      state.active = Math.min(state.active, Math.max(0, state.matches.length - 1));
      sheetRows.replaceChildren(
        ...state.matches.map((i, j) => {
          const r = chatRow(chats[i], i, 'div');
          r.setAttribute('role', 'option');
          r.id = sheetRows.id + '-' + j;
          r.classList.toggle('is-active', j === state.active);
          r.setAttribute('aria-selected', j === state.active ? 'true' : 'false');
          r.addEventListener('pointermove', () => {
            if (state.active !== j) {
              state.active = j;
              renderSheet();
            }
          });
          r.addEventListener('click', (e) => {
            e.stopPropagation();
            api.openChat(i);
          });
          return r;
        })
      );
      if (!state.matches.length) sheetRows.append(h('p', 'wa-sheet-empty', 'No chats, contacts or messages found'));
      input.setAttribute('aria-activedescendant', state.matches.length ? sheetRows.id + '-' + state.active : '');
    };

    input.addEventListener('input', () => {
      state.query = input.value;
      state.active = 0;
      renderSheet();
    });
    input.addEventListener('keydown', (e) => {
      if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
        e.preventDefault();
        if (!state.matches.length) return;
        state.active = (state.active + (e.key === 'ArrowDown' ? 1 : -1) + state.matches.length) % state.matches.length;
        renderSheet();
      } else if (e.key === 'Enter') {
        e.preventDefault();
        if (state.matches.length) api.openChat(state.matches[state.active]);
      } else if (e.key === 'Escape') {
        e.preventDefault();
        e.stopPropagation();
        api.closeSwitcher(true);
      }
    });
    // Ctrl+B and Ctrl+K while the focus is inside the panel, as in the shell.
    el.addEventListener('keydown', (e) => {
      if (!(e.ctrlKey || e.metaKey) || e.altKey || e.shiftKey) return;
      const k = e.key.toLowerCase();
      if (k === 'b') {
        e.preventDefault();
        api.fold(!state.folded);
      } else if (k === 'k') {
        e.preventDefault();
        if (state.sheet) api.closeSwitcher(true);
        else api.openSwitcher(true);
      }
    });

    const api = {
      el,
      w: 900,
      h: d.h || 620,
      radius: 28,
      // Adds a message to the open chat; `media` holds picture factories.
      send(msg) {
        const c = chats[state.current];
        c.thread = (c.thread || []).concat(Object.assign({ out: true }, msg));
        renderThread();
      },
      setAttaching(on) {
        if (d.onAttach) attach.setAttribute('aria-expanded', on ? 'true' : 'false');
      },
      get folded() {
        return state.folded;
      },
      get switcher() {
        return state.sheet;
      },
      get current() {
        return chats[state.current];
      },
      fold(on) {
        state.folded = on;
        el.classList.toggle('is-folded', on);
        renderHeader();
        emit('fold', { folded: on });
      },
      openChat(i) {
        state.current = i;
        chats[i].unread = 0;
        if (state.sheet) api.closeSwitcher();
        renderList();
        renderHeader();
        renderThread();
        emit('chat', { chat: chats[i] });
      },
      openSwitcher(focus) {
        state.sheet = true;
        state.query = '';
        state.active = 0;
        input.value = '';
        el.classList.add('has-sheet');
        renderSheet();
        if (focus) input.focus({ preventScroll: true });
        emit('switcher', { open: true });
      },
      closeSwitcher(focus) {
        if (!state.sheet) return;
        state.sheet = false;
        el.classList.remove('has-sheet');
        if (focus) toggle.focus({ preventScroll: true });
        emit('switcher', { open: false });
      },
      // Types into the switcher one letter at a time (the scripted demo).
      type(text) {
        input.value = text;
        state.query = text;
        state.active = 0;
        renderSheet();
      },
    };
    el.classList.toggle('is-folded', state.folded);
    renderList();
    renderHeader();
    renderThread();
    return api;
  };

  // spotify/NowPlaying.qml player mode: 580 wide, radius 32.
  Views.spotify = (d) => {
    const t = d.track || DEFAULT_TRACK;
    const bar = h('span', 'i-bar', h('span', 'i-bar-fill'));
    bar.firstChild.style.width = (t.pos / t.len) * 100 + '%';
    const vol = h('span', 'i-bar i-bar-vol', h('span', 'i-bar-fill'));
    vol.firstChild.style.width = '62%';
    const el = h('div', 'i-view-inner i-spotify', [
      rv(
        h('div', 'i-s-top', [
          art(t.tone, 64, 10),
          h('div', 'i-s-text', [
            h('b', null, t.title),
            h('span', null, t.artist),
            h('small', null, [glyph('monitor'), 'Isla']),
          ]),
          glyph('heart_outline', 'i-s-like'),
        ]),
        70
      ),
      rv(h('div', 'i-s-progress', [h('span', null, fmt(t.pos)), bar, h('span', null, '-' + fmt(t.len - t.pos))]), 110),
      rv(
        h('div', 'i-s-controls', [
          h('span', 'i-s-side', [glyph('magnify'), glyph('playlist')]),
          h('span', 'i-s-center', [
            glyph('shuffle'),
            glyph('previous'),
            h('span', 'i-s-play', glyph('pause')),
            glyph('next'),
            glyph('repeat'),
          ]),
          h('span', 'i-s-side i-s-vol', [glyph('volume_medium'), vol]),
        ]),
        150
      ),
    ]);
    return { el, w: 580, radius: 32 };
  };

  /* ----------------------------------------------------------------- island */

  class Island {
    constructor(host, opts) {
      // `fit(width)` returns the scale for a state of that width, so a narrow
      // screen shows the resting pill full size and shrinks only wide states.
      this.opts = Object.assign({ scale: 1, fit: null }, opts || {});
      this.host = host;
      this.root = h('div', 'isla');
      this.body = h('div', 'isla-body');
      this.root.append(h('span', 'isla-shoulder isla-shoulder-l'), this.body, h('span', 'isla-shoulder isla-shoulder-r'));
      host.append(this.root);
      this.views = {};
      this.current = null;
      this.w = new Spring(200, 0.44, 0.74);
      this.h = new Spring(32, 0.5, 0.72);
      this.r = new Spring(16, 0.42, 0.9);
      this.s = new Spring(this.opts.scale, 0.5, 0.86, 0.001);
      this.job = (dt) => {
        this.w.step(dt);
        this.h.step(dt);
        this.r.step(dt);
        this.s.step(dt);
        this.paint();
        return this.w.moving || this.h.moving || this.r.moving || this.s.moving;
      };
      this.paint();
    }

    // Builds (or rebuilds) the content of a state.
    define(name, data) {
      const old = this.views[name];
      const view = Views[data && data.view ? data.view : name](data || {});
      view.name = name;
      view.el.classList.add('isla-view');
      view.el.dataset.state = name;
      if (old) {
        old.el.replaceWith(view.el);
        if (this.current === name) view.el.classList.add('is-shown');
      } else this.body.append(view.el);
      view.el.inert = this.current !== name;
      if (view.onResize !== undefined || 'onResize' in view) view.onResize = () => this.refit(name);
      this.views[name] = view;
      this.measure(view);
      return view;
    }

    measure(view) {
      const el = view.el;
      if (view.w === 'auto') {
        // Media slots open on a CSS transition, so the resting width is the
        // slot-less width plus both slots (CompactView.qml artSlot+waveSlot).
        if (view.base === undefined) {
          const row = view.row;
          const had = row.classList.contains('has-media');
          el.classList.add('isla-still-slots');
          row.classList.remove('has-media');
          el.style.width = 'max-content';
          view.base = Math.ceil(el.scrollWidth);
          row.classList.toggle('has-media', had);
          void el.offsetWidth;
          el.classList.remove('isla-still-slots');
        }
        view.width = view.base + (view.media ? 56 : 0);
        view.height = view.h;
      } else if (view.w === 'fit') {
        el.style.width = 'max-content';
        const row = el.firstElementChild;
        view.width = Math.max(view.minW || 0, Math.ceil(row.scrollWidth) + (view.pad || 0));
        view.height = view.h;
      } else {
        view.width = view.w;
        el.style.width = view.width + 'px';
        if (view.h) view.height = view.h;
        else {
          el.style.height = 'auto';
          view.height = Math.ceil(el.offsetHeight);
        }
      }
      el.style.width = view.width + 'px';
      el.style.height = view.height + 'px';
    }

    // Slides album art and the waveform into the compact pill (or out).
    music(on) {
      const view = this.views.compact;
      if (!view) return;
      view.setMusic(on);
      this.refit('compact');
    }

    // Fonts arriving late change text widths: measure every state again.
    remeasure() {
      for (const view of Object.values(this.views)) {
        delete view.base;
        this.measure(view);
      }
      if (this.current) this.target(this.views[this.current]);
    }

    refit(name) {
      const view = this.views[name];
      if (!view) return;
      this.measure(view);
      if (this.current === name) this.target(view);
    }

    target(view) {
      const growing = !['compact', 'nav', 'minimal'].includes(view.name);
      this.w.response = growing ? 0.44 : 0.38;
      this.w.damping = growing ? 0.74 : 0.86;
      this.h.response = growing ? 0.5 : 0.4;
      this.h.damping = growing ? 0.72 : 0.88;
      this.w.set(view.width);
      this.h.set(view.height);
      this.r.set(view.radius);
      if (this.opts.fit) this.s.set(this.opts.fit(view.width));
      Ticker.add(this.job);
      this.paint();
    }

    show(name) {
      const view = this.views[name];
      if (!view) throw new Error('Isla: unknown state ' + name);
      if (this.current && this.current !== name) {
        const prev = this.views[this.current];
        prev.el.classList.remove('is-shown');
        prev.el.inert = true;
      }
      this.current = name;
      this.root.dataset.state = name;
      view.el.inert = false;
      // Force a style flush so the incoming transition always runs.
      void view.el.offsetWidth;
      view.el.classList.add('is-shown');
      this.target(view);
      if (this.opts.onState) this.opts.onState(name);
    }

    setScale(scale) {
      this.s.set(scale);
      Ticker.add(this.job);
    }

    // Re-applies `fit` to the state on screen (viewport resized).
    refitScale() {
      if (this.opts.fit && this.current) this.setScale(this.opts.fit(this.views[this.current].width));
    }

    // Jump straight to the resting size (exports, first paint).
    settle() {
      this.w.snap();
      this.h.snap();
      this.r.snap();
      this.s.snap();
      this.paint();
    }

    paint() {
      const w = this.w.value, hgt = this.h.value;
      const r = Math.max(0, Math.min(this.r.value, hgt / 2, w / 2));
      this.body.style.width = w + 'px';
      this.body.style.height = hgt + 'px';
      this.body.style.borderBottomLeftRadius = r + 'px';
      this.body.style.borderBottomRightRadius = r + 'px';
      const shadow = 0.55 * Math.max(0, Math.min(1, (hgt - 32) / 40));
      this.body.style.setProperty('--shadow', shadow.toFixed(3));
      this.root.style.transform = `scale(${this.s.value})`;
    }
  }

  window.Isla = { Island, Spring, Ticker, Views, G, glyph, h, rv, legible, applyPalette, reduced, workspaceStrip, waveform, art, appIcon };
})();
