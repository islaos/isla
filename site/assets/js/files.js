/*
 * Isla Files, recreated for the web: the Desk that grows out of the pill
 * (Super+E), Quick Look, search, the shelf, print and scan sheets, and the
 * WhatsApp picker that buds under the WhatsApp panel. Layout and sizes
 * follow Isla's files/ QML; the files are samples, nobody's real home.
 *
 * Adds `Isla.Views.files` (a state for Island) and `Isla.Files.picker`.
 */
(function () {
  'use strict';

  const { Spring, Ticker, Views, glyph, h, rv, reduced, waveform } = window.Isla;

  /* ------------------------------------------------------------- file kinds */

  // files/FileIcons.qml: a glyph and a tint on black per kind.
  const KINDS = {
    folder: { g: 'folder', tint: '#9db8e0', label: 'Folder' },
    image: { g: 'f_image', tint: '#e8a26b', label: 'Image', app: 'Image Viewer' },
    video: { g: 'f_video', tint: '#c99cf0', label: 'Video', app: 'Videos' },
    audio: { g: 'f_audio', tint: '#d8a0e8', label: 'Audio', app: 'Music' },
    pdf: { g: 'f_pdf', tint: '#ef7a6e', label: 'PDF', app: 'Document Viewer' },
    text: { g: 'f_text', tint: '#cfcfcf', label: 'Text', app: 'Text Editor' },
    sheet: { g: 'f_sheet', tint: '#6cc58a', label: 'Spreadsheet', app: 'LibreOffice Calc' },
    archive: { g: 'f_archive', tint: '#e3c060', label: 'Archive', app: 'Archive Manager' },
    doc: { g: 'f_doc', tint: '#7fa8f0', label: 'Document', app: 'LibreOffice Writer' },
    other: { g: 'f_other', tint: '#bdbdbd', label: 'File', app: 'Text Editor' },
  };
  const EXT = {
    pdf: 'pdf', jpg: 'image', jpeg: 'image', png: 'image', webp: 'image', mp4: 'video', webm: 'video',
    mp3: 'audio', m4a: 'audio', flac: 'audio', txt: 'text', md: 'text', ods: 'sheet', csv: 'sheet',
    zip: 'archive', iso: 'archive', odt: 'doc',
  };
  const kindOf = (name) => EXT[(name.split('.').pop() || '').toLowerCase()] || 'other';
  const K = (e) => KINDS[e.kind] || KINDS.other;
  const PRINTABLE = new Set(['pdf', 'image', 'text']);
  const MEDIA = new Set(['image', 'video']);

  function fmtSize(b) {
    if (b < 1024) return b + ' bytes';
    if (b < 1024 * 1024) return Math.round(b / 1024) + ' KB';
    if (b < 1024 * 1024 * 1024) return (b / 1048576).toFixed(1) + ' MB';
    return (b / 1073741824).toFixed(1) + ' GB';
  }
  const KB = 1024, MB = 1048576;

  /* --------------------------------------------------------------- pictures */

  // Drawn thumbnails: little scenes for photos and videos, paper for
  // documents, the kind's glyph for the rest.
  function scene(name) {
    const s = h('span', 'pic pic-' + name);
    const parts = { sea: 4, ferry: 4, peaks: 3, night: 6, garden: 3, tram: 3, tiles: 0, kitchen: 5, hall: 4, paint: 4, plan: 4, shot: 4, toast: 4 };
    for (let i = 0; i < (parts[name] || 0); i++) s.append(h('i'));
    s.setAttribute('aria-hidden', 'true');
    return s;
  }
  function paper(kind) {
    const p = h('span', 'paper paper-' + kind, [h('i', 'paper-head'), h('i', 'paper-lines')]);
    if (kind === 'pdf') p.append(h('b', 'paper-tag', 'PDF'));
    if (kind === 'sheet') p.append(h('b', 'paper-tag is-sheet', 'SHEET'));
    p.setAttribute('aria-hidden', 'true');
    return p;
  }
  function kindTile(entry) {
    const t = h('span', 'kindtile', glyph(K(entry).g));
    t.style.color = K(entry).tint;
    t.setAttribute('aria-hidden', 'true');
    return t;
  }
  function thumb(entry) {
    if (entry.scene) {
      const s = scene(entry.scene);
      if (entry.kind === 'video') s.append(h('b', 'pic-dur', [glyph('play'), entry.dur]));
      return s;
    }
    if (['pdf', 'text', 'sheet', 'doc'].includes(entry.kind)) return paper(entry.kind);
    return kindTile(entry);
  }

  /* ------------------------------------------------------------------ store */

  // A small file system: Home, two drives and the Trash, shared by the
  // Desk and the picker the way both share isla-files in the shell.
  let clock = 1000;
  const F = (name, size, when, t, extra) => Object.assign({ name, kind: kindOf(name), size, when, t }, extra || {});
  const D = (name, kids, extra) => Object.assign({ name, kind: 'folder', dir: true, kids, when: 'Sep 30', t: 0 }, extra || {});

  function makeTree() {
    const apartment = D(
      'Apartment',
      [
        D('Floor plans', [
          F('ground_floor.png', 840 * KB, 'Sep 21', 40, { scene: 'plan' }),
          F('first_floor.png', 790 * KB, 'Sep 21', 39, { scene: 'plan' }),
          F('measurements.txt', 1 * KB, 'Sep 21', 38, {
            lines: [
              'Living room 4.2 x 3.6 m',
              'Bedroom 3.4 x 3.1 m',
              'Kitchen 2.8 x 2.4 m, window 1.2 m wide',
              'Hall 1.1 m wide, enough for the sofa',
            ],
          }),
        ], { when: 'Sep 21', t: 41 }),
        F('lease_2026.pdf', 412 * KB, 'Today 09:14', 120, { pages: 3 }),
        F('kitchen_before.jpg', 2.4 * MB, 'Yesterday', 110, { scene: 'kitchen', dims: '4032 x 3024' }),
        F('walkthrough.mp4', 48.2 * MB, 'Yesterday', 109, { scene: 'hall', dur: '0:24', secs: 24 }),
        F('notes_for_landlord.txt', 2 * KB, 'Sep 30', 90, {
          lines: [
            'Questions for the landlord',
            '',
            '- Is the deposit returned within 30 days of moving out?',
            '- The lease says small pets are fine. Does that include a cat?',
            '- Who fixes the extractor fan in the kitchen?',
            '- Can we paint the bedroom? Samples are in paint_samples.png.',
            '- Meter readings on move-in day: water 0412, power 18877.',
          ],
        }),
        F('receipts_september.zip', 4.8 * MB, 'Sep 30', 89),
        F('inventory_checklist.ods', 38 * KB, 'Sep 29', 80),
        F('paint_samples.png', 1.1 * MB, 'Sep 27', 70, { scene: 'paint', dims: '2400 x 1600' }),
        F('utilities_setup.pdf', 96 * KB, 'Sep 24', 60, { pages: 2 }),
        F('moving_budget.ods', 21 * KB, 'Sep 22', 50),
      ],
      { when: 'Today 09:14', t: 120 }
    );
    const lisbon = D(
      'Lisbon weekend',
      [
        F('miradouro_sunset.jpg', 3.1 * MB, 'Aug 17', 30, { scene: 'sea', dims: '4032 x 3024' }),
        F('river_ferry.mp4', 31.4 * MB, 'Aug 17', 29, { scene: 'ferry', dur: '0:18', secs: 18 }),
        F('azulejos_detail.jpg', 2.7 * MB, 'Aug 16', 28, { scene: 'tiles', dims: '3024 x 3024' }),
        F('tram_28.jpg', 2.9 * MB, 'Aug 16', 27, { scene: 'tram', dims: '3024 x 4032' }),
        F('night_bairro.jpg', 3.4 * MB, 'Aug 16', 26, { scene: 'night', dims: '4032 x 3024' }),
        F('estrela_garden.jpg', 2.2 * MB, 'Aug 15', 25, { scene: 'garden', dims: '4032 x 3024' }),
      ],
      { when: 'Aug 17', t: 30 }
    );
    const home = D('Home', [
      D('Desktop', [
        F('inventory_checklist.ods', 41 * KB, 'Today 08:10', 118),
        F('todo.txt', 1 * KB, 'Today 08:02', 117, {
          lines: ['Book the van for Saturday', 'Cancel the old internet contract', 'Ask about the pets clause before signing', 'Return the drill to Theo'],
        }),
      ], { when: 'Today 08:10', t: 118 }),
      D('Documents', [
        apartment,
        D('Taxes 2025', [
          F('return_summary.pdf', 1.4 * MB, 'Sep 30', 88, { pages: 4 }),
          F('deductions.ods', 54 * KB, 'Sep 29', 79),
          F('donations_2025.ods', 18 * KB, 'Sep 12', 20),
        ], { when: 'Sep 30', t: 88 }),
        D('Work', [
          F('reference_letter.pdf', 188 * KB, 'Today 07:45', 116, { pages: 1 }),
          F('payslip_september.pdf', 95 * KB, 'Sep 30', 87, { pages: 1 }),
          F('contract_2026.odt', 64 * KB, 'Sep 2', 10),
        ], { when: 'Today 07:45', t: 116 }),
        F('recipes.md', 3 * KB, 'Sep 8', 15, {
          lines: ['# Weeknight', '- Lemon pasta with peas', '- Chickpea curry, double the ginger', '- Shakshuka for two'],
        }),
      ], { when: 'Today 09:14', t: 120 }),
      D('Downloads', [
        F('deposit_receipt.pdf', 142 * KB, 'Today 08:31', 119, { pages: 1 }),
        F('boarding_pass.pdf', 210 * KB, 'Sep 28', 75, { pages: 1 }),
        F('wallpaper_dunes.jpg', 2.2 * MB, 'Sep 26', 65, { scene: 'sea', dims: '3840 x 2160' }),
        F('dataset_sample.csv', 1.1 * MB, 'Sep 19', 35, { lines: ['city,trips,minutes', 'Lisbon,412,18.4', 'Porto,233,21.0', 'Braga,96,16.2'] }),
        F('font-pack.zip', 14.6 * MB, 'Sep 13', 22),
      ], { when: 'Today 08:31', t: 119 }),
      D('Music', [
        F('voice_memo_0930.m4a', 4.4 * MB, 'Sep 30', 86, { dur: '2:41', secs: 161 }),
        F('rehearsal_take3.flac', 38.2 * MB, 'Sep 18', 33, { dur: '4:05', secs: 245 }),
      ], { when: 'Sep 30', t: 86 }),
      D('Pictures', [
        D('Screenshots', [
          F('Screenshot 2026-10-04 21-14.png', 412 * KB, 'Yesterday', 108, { scene: 'shot', dims: '2560 x 1440' }),
          F('Screenshot 2026-10-02 10-03.png', 380 * KB, 'Oct 2', 95, { scene: 'shot', dims: '2560 x 1440' }),
        ], { when: 'Yesterday', t: 108 }),
        lisbon,
        F('wallpaper_peaks.jpg', 3.8 * MB, 'Sep 3', 12, { scene: 'peaks', dims: '3840 x 2160' }),
      ], { when: 'Yesterday', t: 108 }),
      D('Videos', [
        F('birthday_toast.mp4', 62.1 * MB, 'Sep 14', 23, { scene: 'toast', dur: '0:41', secs: 41 }),
        F('timelapse_clouds.mp4', 120.5 * MB, 'Sep 3', 11, { scene: 'peaks', dur: '0:30', secs: 30 }),
      ], { when: 'Sep 14', t: 23 }),
    ]);
    const usb = D('USB drive', [
      F('slides_final.pdf', 6.2 * MB, 'Sep 25', 64, { pages: 12 }),
      D('photos_backup', [F('IMG_0412.jpg', 3.1 * MB, 'Jul 2', 5, { scene: 'garden', dims: '4032 x 3024' })], { when: 'Jul 2', t: 5 }),
      F('installer.iso', 2.9 * 1073741824, 'Aug 30', 8),
    ], { usage: [41, 64] });
    const backup = D('Backup disk', [
      D('Backups', [F('home-2026-09-28.tar.zst', 18.4 * 1073741824, 'Sep 28', 74)], { when: 'Sep 28', t: 74 }),
      D('Photos 2024', [F('IMG_2024_0101.jpg', 2.8 * MB, 'Jan 1', 1, { scene: 'night', dims: '4032 x 3024' })], { when: 'Jan 1', t: 1 }),
    ], { usage: [1210, 2000] });
    return { home, usb, backup };
  }

  const Store = {
    roots: null,
    trash: [],
    index: new Map(),
    listeners: new Set(),
    init() {
      const { home, usb, backup } = makeTree();
      this.roots = [
        ['~', home],
        ['/media/usb', usb],
        ['/media/backup', backup],
      ];
      this.trash = [
        { node: F('old_lease_2024.pdf', 380 * KB, 'Sep 29', 79, { pages: 3 }), from: '~/Documents/Apartment' },
        { node: F('IMG_2231.jpg', 2.6 * MB, 'Sep 20', 36, { scene: 'garden', dims: '4032 x 3024' }), from: '~/Pictures' },
        { node: F('draft_notes.txt', 1 * KB, 'Sep 12', 21, { lines: ['Nothing worth keeping here.'] }), from: '~/Desktop' },
      ];
      this.reindex();
    },
    reindex() {
      this.index.clear();
      const walk = (node, path, parent) => {
        node.path = path;
        node.parent = parent;
        this.index.set(path, node);
        if (node.dir) node.kids.forEach((k) => walk(k, path + '/' + k.name, node));
      };
      this.roots.forEach(([path, node]) => walk(node, path, null));
      this.trash.forEach((t) => {
        t.node.path = 'trash:///' + t.node.name;
        t.node.parent = null;
        t.node.from = t.from;
        this.index.set(t.node.path, t.node);
      });
    },
    changed() {
      this.reindex();
      this.listeners.forEach((fn) => fn());
    },
    get(path) {
      return this.index.get(path);
    },
    files() {
      return Array.from(this.index.values()).filter((n) => !n.dir && !n.path.startsWith('trash:'));
    },
    recent() {
      return this.files()
        .filter((n) => n.path.startsWith('~'))
        .sort((a, b) => b.t - a.t)
        .slice(0, 12);
    },
    list(path) {
      if (path === 'recent:') return this.recent();
      if (path === 'trash:') return this.trash.map((t) => t.node);
      const node = this.get(path);
      return node && node.dir ? node.kids.slice() : [];
    },
    has(dir, name) {
      return dir.kids.find((k) => k.name === name);
    },
    // Nautilus' keep-both names: name (2).ext.
    freeName(dir, name) {
      const dot = name.lastIndexOf('.');
      const stem = dot > 0 ? name.slice(0, dot) : name;
      const ext = dot > 0 ? name.slice(dot) : '';
      for (let n = 2; ; n++) {
        const candidate = `${stem} (${n})${ext}`;
        if (!this.has(dir, candidate)) return candidate;
      }
    },
    detach(node) {
      if (node.path.startsWith('trash:')) this.trash = this.trash.filter((t) => t.node !== node);
      else node.parent.kids = node.parent.kids.filter((k) => k !== node);
    },
    put(dir, node) {
      dir.kids.push(node);
    },
  };
  Store.init();

  /* -------------------------------------------------------------- utilities */

  const tidy = (path) => (path.startsWith('~') ? path : path.replace(/^\/media\/usb/, 'USB drive').replace(/^\/media\/backup/, 'Backup disk'));
  const nameOfPath = (path) => {
    if (path === '~') return 'Home';
    if (path === 'recent:') return 'Recent';
    if (path === 'trash:') return 'Trash';
    const node = Store.get(path);
    return node ? node.name : path.split('/').pop();
  };
  // "Documents / Apartment", for search hits and the picker.
  const parentLabel = (node) => {
    const p = node.from || (node.parent ? node.parent.path : '');
    if (p === '~') return 'Home';
    return tidy(p).replace(/^~\//, '').split('/').join(' / ');
  };
  function button(cls, children, label, run) {
    const b = h('button', cls, children);
    b.type = 'button';
    if (label) b.setAttribute('aria-label', label);
    if (run)
      b.addEventListener('click', (e) => {
        e.stopPropagation();
        run(e);
      });
    return b;
  }
  function keycaps(keys, text) {
    return h('span', 'fk-hint', [...keys.map((k) => h('kbd', 'fk', k)), h('span', null, text)]);
  }
  // Scrolls `child` into view inside `box` (its offset parent) only, never
  // the page.
  function ensureVisible(box, child) {
    if (!box || !child) return;
    const top = child.offsetTop;
    if (top < box.scrollTop) box.scrollTop = top - 4;
    else if (top + child.offsetHeight > box.scrollTop + box.clientHeight) box.scrollTop = top + child.offsetHeight - box.clientHeight + 4;
  }
  // A node's box in the view's own (unscaled) pixels.
  function localRect(el, node) {
    const r = el.getBoundingClientRect();
    const k = r.width / el.offsetWidth || 1;
    const b = node.getBoundingClientRect();
    return { x: (b.left - r.left) / k, y: (b.top - r.top) / k, w: b.width / k, h: b.height / k };
  }
  // Pointer position in the view's own (unscaled) pixels.
  function localPoint(el, e) {
    const r = el.getBoundingClientRect();
    const k = r.width / el.offsetWidth || 1;
    return { x: (e.clientX - r.left) / k, y: (e.clientY - r.top) / k };
  }
  let uid = 0;
  const nextId = (p) => p + '-' + ++uid;
  const isTyping = (e) => e.target instanceof HTMLInputElement || e.target instanceof HTMLTextAreaElement || e.target instanceof HTMLSelectElement;

  /* ------------------------------------------------------------- Quick Look */

  // files/QuickLook.qml: the file large over its host, one overlay for the
  // Desk, search and the picker. Arrows walk through the host's entries.
  function quickLook(host, opts) {
    let entries = [];
    let index = 0;
    let timer = 0;
    const back = h('div', 'ql-back');
    const card = h('div', 'ql-card');
    card.setAttribute('role', 'dialog');
    card.setAttribute('aria-modal', 'true');
    card.tabIndex = -1;
    back.append(card);
    back.addEventListener('click', (e) => {
      e.stopPropagation();
      if (e.target === back) api.close(true);
    });
    card.addEventListener('keydown', (e) => {
      if (api.handleKey(e)) {
        e.preventDefault();
        e.stopPropagation();
      }
    });

    const stop = () => {
      clearInterval(timer);
      timer = 0;
    };

    // A player for video and audio: plays on open, with its sound on.
    function player(entry, picture) {
      let t = 0;
      let playing = !reduced();
      const total = entry.secs || 24;
      const fill = h('span', 'i-bar-fill');
      const time = h('span', 'ql-time');
      const toggle = button('ql-play', glyph('pause'), 'Pause', () => set(!playing));
      const sound = h('span', 'ql-sound', [glyph('volume_high'), waveform()]);
      const bar = h('div', 'ql-player', [toggle, time, h('span', 'i-bar ql-progress', fill), sound]);
      const paint = () => {
        fill.style.width = (t / total) * 100 + '%';
        time.textContent = `${Math.floor(t / 60)}:${String(Math.floor(t % 60)).padStart(2, '0')} / ${entry.dur}`;
        toggle.firstChild.textContent = playing ? window.Isla.G.pause : window.Isla.G.play;
        toggle.setAttribute('aria-label', playing ? 'Pause' : 'Play');
        sound.classList.toggle('is-quiet', !playing);
      };
      const set = (on) => {
        playing = on;
        stop();
        if (on)
          timer = setInterval(() => {
            t = (t + 0.25) % total;
            paint();
          }, 250);
        paint();
      };
      set(playing);
      return h('div', 'ql-media' + (entry.kind === 'audio' ? ' is-audio' : ''), [picture, bar]);
    }

    function body(entry) {
      const k = entry.kind;
      if (entry.dir) {
        const n = entry.kids ? entry.kids.length : 0;
        return h('div', 'ql-none', [kindTile(entry), h('b', null, entry.name), h('span', null, n + (n === 1 ? ' item' : ' items'))]);
      }
      if (k === 'image') return h('div', 'ql-image', scene(entry.scene));
      if (k === 'video') return player(entry, h('div', 'ql-image is-video', scene(entry.scene)));
      if (k === 'audio') return player(entry, h('div', 'ql-audio', [kindTile(entry), h('b', null, entry.name)]));
      if (k === 'pdf') {
        const pages = h('div', 'ql-pages');
        for (let i = 0; i < Math.min(entry.pages || 1, 6); i++) pages.append(h('div', 'ql-page', [paper('pdf'), h('span', null, 'Page ' + (i + 1))]));
        return pages;
      }
      if (entry.lines) return h('pre', 'ql-text', entry.lines.join('\n'));
      return h('div', 'ql-none', [kindTile(entry), h('b', null, entry.name), h('span', null, 'No preview for this kind of file')]);
    }
    function meta(entry) {
      if (entry.dir) return 'Folder';
      const k = K(entry);
      const bits = [k.label];
      if (entry.pages) bits.push(entry.pages + (entry.pages === 1 ? ' page' : ' pages'));
      if (entry.dims) bits.push(entry.dims);
      if (entry.dur) bits.push(entry.dur);
      bits.push(fmtSize(entry.size));
      return bits.join(', ');
    }
    function render(focus) {
      stop();
      const entry = entries[index];
      const k = K(entry);
      const icon = glyph(k.g, 'ql-kind');
      icon.style.color = k.tint;
      const openLabel = entry.dir ? 'Open folder' : 'Open in ' + k.app;
      const open = button('ql-open', openLabel, null, () => opts.onOpen && opts.onOpen(entry));
      const close = button('ql-close', glyph('close'), 'Close Quick Look', () => api.close(true));
      const arrows = opts.arrows === 'horizontal' ? ['Left', 'Right'] : ['Up', 'Down'];
      card.replaceChildren(
        h('div', 'ql-head', [icon, h('div', 'ql-title', [h('b', null, entry.name), h('span', null, meta(entry))]), open, close]),
        h('div', 'ql-body', body(entry)),
        h('div', 'ql-foot', [keycaps([opts.closeKey || 'Space'], 'Close'), keycaps(arrows, 'Previous or next file')])
      );
      card.setAttribute('aria-label', 'Quick Look, ' + entry.name);
      if (focus) card.focus({ preventScroll: true });
    }

    const api = {
      get isOpen() {
        return back.isConnected;
      },
      open(list, i, focus) {
        entries = list;
        index = Math.max(0, Math.min(i, list.length - 1));
        if (!entries.length) return;
        host.append(back);
        void back.offsetWidth;
        back.classList.add('is-on');
        render(focus !== false);
      },
      move(d) {
        if (!entries.length) return;
        index = (index + d + entries.length) % entries.length;
        render(true);
        if (opts.onMove) opts.onMove(entries[index], index);
      },
      close(focus) {
        if (!back.isConnected) return;
        stop();
        back.classList.remove('is-on');
        back.remove();
        if (opts.onClose) opts.onClose(focus);
      },
      handleKey(e) {
        const k = e.key;
        if (k === 'Escape' || (k === ' ' && !e.shiftKey && opts.closeKey !== 'P') || (opts.closeKey === 'P' && (k === 'p' || k === 'P' || k === ' '))) {
          api.close(true);
          return true;
        }
        if (k === 'ArrowDown' || k === 'ArrowRight') {
          api.move(1);
          return true;
        }
        if (k === 'ArrowUp' || k === 'ArrowLeft') {
          api.move(-1);
          return true;
        }
        if (k === 'Enter') {
          if (opts.onOpen) opts.onOpen(entries[index]);
          return true;
        }
        return false;
      },
    };
    return api;
  }

  /* ------------------------------------------------------------------- Desk */

  const PLACES = [
    { path: '~', label: 'Home', g: 'home' },
    { path: 'recent:', label: 'Recent', g: 'recent' },
    { group: 'Folders' },
    { path: '~/Desktop', label: 'Desktop', g: 'desktop' },
    { path: '~/Documents', label: 'Documents', g: 'document' },
    { path: '~/Downloads', label: 'Downloads', g: 'downloads' },
    { path: '~/Pictures', label: 'Pictures', g: 'pictures' },
    { path: '~/Pictures/Screenshots', label: 'Screenshots', g: 'screenshots' },
    { path: '~/Videos', label: 'Videos', g: 'videos' },
    { path: '~/Music', label: 'Music', g: 'music' },
    { group: 'Drives' },
    { path: '/media/usb', label: 'USB drive', g: 'usb', eject: true },
    { path: '/media/backup', label: 'Backup disk', g: 'drive' },
    { path: 'trash:', label: 'Trash', g: 'trash' },
    { group: 'Network' },
    { path: 'scan:', label: 'Office scanner', g: 'scanner' },
  ];

  const PRINTERS = [
    { id: 'laser', name: 'Office laser printer', state: 'Ready', color: false, duplex: true, paper: ['A4', 'Letter', 'A5'] },
    { id: 'photo', name: 'Studio photo printer', state: 'Ready', color: true, duplex: false, paper: ['A4', '10 x 15 cm', '13 x 18 cm'] },
  ];

  // FilesView.qml: 1040 by 680, radius 28. Places on the left, a toolbar
  // with history, path bar, view and shelf over the list or grid, jobs and
  // a status line at the bottom.
  Views.files = (d) => {
    const say = (text) => d.onStatus && d.onStatus(text);
    const state = {
      path: d.start || '~/Documents/Apartment',
      back: [],
      fwd: [],
      view: 'list',
      sel: new Set(),
      cursor: 0,
      anchor: 0,
      shelf: [],
      shelfOpen: false,
      search: null,
      scanning: false,
      editingPath: false,
      ejected: false,
      jobs: [],
      sheet: null,
    };
    // Already on the shelf: files collected earlier from other folders.
    ['~/Downloads/deposit_receipt.pdf', '~/Documents/Work/reference_letter.pdf', '~/Desktop/inventory_checklist.ods'].forEach((p) => {
      const n = Store.get(p);
      if (n) state.shelf.push(n);
    });

    const el = h('div', 'i-view-inner i-files');
    const frame = rv(h('div', 'fd-frame'), 60, '0.97');
    el.append(frame);

    /* sidebar */
    const sidebar = h('nav', 'fd-side');
    sidebar.setAttribute('aria-label', 'Places');
    const usage = h('div', 'fd-usage');

    /* toolbar */
    const backBtn = button('fd-icon', glyph('back'), 'Back', () => goBack());
    const fwdBtn = button('fd-icon', glyph('forward'), 'Forward', () => goForward());
    const crumbs = h('div', 'fd-crumbs');
    const pathInput = h('input', 'fd-pathinput');
    pathInput.type = 'text';
    pathInput.spellcheck = false;
    pathInput.autocomplete = 'off';
    pathInput.setAttribute('aria-label', 'Type a path');
    const pathBar = h('div', 'fd-path', [crumbs, pathInput]);
    pathBar.addEventListener('dblclick', (e) => {
      if (e.target === pathBar || e.target === crumbs) editPath();
    });
    const searchLabel = h('span');
    const searchBtn = button('fd-searchbtn', [glyph('magnify'), searchLabel], 'Search', () => (state.search ? closeSearch(true) : openSearch('', true)));
    const listBtn = button('fd-seg', glyph('list'), 'List', () => setView('list'));
    const gridBtn = button('fd-seg', glyph('grid'), 'Grid', () => setView('grid'));
    const shelfBadge = h('span', 'fd-badge');
    const shelfBtn = button('fd-icon', [glyph('tray_full'), shelfBadge], 'Shelf (Ctrl+Shift+S)', () => toggleShelf());
    const emptyTrashBtn = button('fd-pillbtn is-danger', 'Empty Trash', null, () => confirmEmptyTrash());
    const toolbar = h('div', 'fd-toolbar', [
      h('div', 'fd-history', [backBtn, fwdBtn]),
      pathBar,
      h('div', 'fd-tools', [searchBtn, h('div', 'fd-segs', [listBtn, gridBtn]), emptyTrashBtn, shelfBtn]),
    ]);

    /* content */
    const listbox = h('div', 'fd-items');
    listbox.tabIndex = 0;
    listbox.setAttribute('role', 'listbox');
    listbox.setAttribute('aria-multiselectable', 'true');
    listbox.id = nextId('fd-items');
    const header = h('div', 'fd-header', [
      h('span', null, 'Name'),
      h('span', 'fd-col-size', 'Size'),
      h('span', 'fd-col-when', 'Modified'),
    ]);
    const empty = h('div', 'fd-empty');
    const browse = h('div', 'fd-browse', [header, listbox, empty]);
    const searchHost = h('div', 'fd-searchhost');
    const scanHost = h('div', 'fd-scanhost');
    const content = h('div', 'fd-content', [browse, searchHost, scanHost]);
    const jobsEl = h('div', 'fd-jobs');
    const countEl = h('span', 'fd-count');
    const hintsEl = h('span', 'fd-hints');
    const statusEl = h('div', 'fd-status', [countEl, hintsEl]);
    const main = h('div', 'fd-main', [toolbar, content, jobsEl, statusEl]);

    /* shelf */
    const shelfEl = h('aside', 'fd-shelf');
    shelfEl.setAttribute('aria-label', 'Shelf');
    frame.append(sidebar, main, shelfEl);

    /* overlays: menu, sheets, Quick Look */
    const menuLayer = h('div', 'fd-menulayer');
    menuLayer.addEventListener('pointerdown', (e) => {
      if (e.target === menuLayer) closeMenu(false);
    });
    menuLayer.addEventListener('contextmenu', (e) => {
      if (e.target === menuLayer) {
        e.preventDefault();
        closeMenu(false);
      }
    });
    const sheetLayer = h('div', 'fd-sheetlayer');
    el.append(menuLayer, sheetLayer);

    const look = quickLook(el, {
      arrows: 'vertical',
      onMove: (entry) => {
        const i = entries().indexOf(entry);
        if (i >= 0) {
          state.cursor = i;
          selectOnly(i);
        }
      },
      onClose: (focus) => focus && refocus(),
      onOpen: (entry) => {
        look.close(false);
        openEntry(entry);
      },
    });

    /* -------------------------------------------------- listing and paths */

    function entries() {
      const list = Store.list(state.path);
      if (state.path === 'recent:' || state.path === 'trash:') return list;
      return list.sort((a, b) => (b.dir ? 1 : 0) - (a.dir ? 1 : 0) || a.name.localeCompare(b.name, 'en', { numeric: true }));
    }
    const isVirtual = () => state.path.endsWith(':');
    const canWrite = () => !isVirtual();

    function navigate(path, opts) {
      if (path === 'scan:') return openScan();
      if (!Store.get(path) && !path.endsWith(':')) return say(`No folder at ${tidy(path)}.`);
      closeSearch(false);
      closeScan(false);
      if (path !== state.path && !(opts && opts.history === false)) {
        state.back.push(state.path);
        state.fwd = [];
      }
      state.path = path;
      state.sel = new Set();
      state.cursor = 0;
      state.anchor = 0;
      if (opts && opts.select) {
        const list = entries();
        opts.select.forEach((p) => state.sel.add(p));
        const i = list.findIndex((e) => opts.select.includes(e.path));
        state.cursor = state.anchor = Math.max(0, i);
      }
      render();
      if (!(opts && opts.quiet)) say(`${nameOfPath(path)}: ${countText()}.`);
    }
    function goBack() {
      if (!state.back.length) return;
      state.fwd.push(state.path);
      const prev = state.path;
      const to = state.back.pop();
      navigate(to, { history: false, select: [prev] });
    }
    function goForward() {
      if (!state.fwd.length) return;
      state.back.push(state.path);
      navigate(state.fwd.pop(), { history: false });
    }
    function goUp() {
      const node = Store.get(state.path);
      if (node && node.parent) navigate(node.parent.path, { select: [node.path] });
    }

    function countText() {
      const list = entries();
      const n = list.length;
      if (!state.sel.size) return n + (n === 1 ? ' item' : ' items');
      let bytes = 0;
      let dirs = 0;
      list.forEach((e) => state.sel.has(e.path) && (e.dir ? dirs++ : (bytes += e.size)));
      return state.sel.size + ' selected' + (state.sel.size > dirs ? ', ' + fmtSize(bytes) : '');
    }
    function selected() {
      return entries().filter((e) => state.sel.has(e.path));
    }
    // The menu, print and shelf act on the selection, else the cursor.
    function targets() {
      const sel = selected();
      if (sel.length) return sel;
      const cur = entries()[state.cursor];
      return cur ? [cur] : [];
    }

    /* ------------------------------------------------------------ render */

    function renderSidebar() {
      const nodes = [];
      let host = null;
      PLACES.forEach((p) => {
        if (p.group) {
          host = h('div', 'fd-side-group', h('span', 'fd-side-label', p.group));
          nodes.push(host);
          return;
        }
        if (p.eject && state.ejected) return;
        const current = state.scanning ? p.path === 'scan:' : p.path === state.path;
        const count = p.path === 'trash:' && Store.trash.length ? h('span', 'fd-side-count', String(Store.trash.length)) : null;
        const row = button('fd-place' + (current ? ' is-current' : ''), [glyph(p.g, 'fd-place-g'), h('span', 'fd-place-name', p.label), count], null, () => {
          navigate(p.path);
          refocus();
        });
        if (current) row.setAttribute('aria-current', 'true');
        const wrap = h('div', 'fd-place-row', row);
        if (p.eject)
          wrap.append(
            button('fd-eject', glyph('eject'), 'Eject USB drive', () => {
              state.ejected = true;
              if (state.path.startsWith('/media/usb')) navigate('~', { quiet: true });
              renderSidebar();
              say('USB drive ejected. It is safe to remove.');
              refocus();
            })
          );
        if (host) host.append(wrap);
        else nodes.push(wrap);
      });
      sidebar.replaceChildren(...nodes, usage);
      const drive = state.path.startsWith('/media/') ? Store.get(state.path.split('/').slice(0, 3).join('/')) : null;
      const [used, total] = drive && drive.usage ? [drive.usage[1] - drive.usage[0], drive.usage[1]] : [300, 512];
      const bar = h('span', 'fd-usage-bar', h('span'));
      bar.firstChild.style.width = (used / total) * 100 + '%';
      usage.replaceChildren(h('span', null, `${total - used} GB free of ${total} GB`), bar);
    }

    function renderToolbar() {
      backBtn.disabled = !state.back.length;
      fwdBtn.disabled = !state.fwd.length;
      const name = state.path === '~' || isVirtual() ? 'Home' : nameOfPath(state.path);
      searchLabel.textContent = 'Search in ' + name;
      searchBtn.setAttribute('aria-pressed', state.search ? 'true' : 'false');
      listBtn.setAttribute('aria-pressed', state.view === 'list' ? 'true' : 'false');
      gridBtn.setAttribute('aria-pressed', state.view === 'grid' ? 'true' : 'false');
      shelfBtn.setAttribute('aria-pressed', state.shelfOpen ? 'true' : 'false');
      shelfBadge.textContent = state.shelf.length ? String(state.shelf.length) : '';
      shelfBadge.hidden = !state.shelf.length;
      emptyTrashBtn.hidden = state.path !== 'trash:';
      emptyTrashBtn.disabled = !Store.trash.length;
      // Breadcrumbs from Home (or the drive) down to here.
      pathBar.classList.toggle('is-editing', state.editingPath);
      if (state.editingPath) return;
      const parts = [];
      if (state.scanning) parts.push(['scan:', 'Office scanner']);
      else if (isVirtual()) parts.push([state.path, nameOfPath(state.path)]);
      else {
        let node = Store.get(state.path);
        while (node) {
          parts.unshift([node.path, node.parent ? node.name : node.path === '~' ? 'Home' : node.name]);
          node = node.parent;
        }
      }
      crumbs.replaceChildren(
        ...parts.flatMap(([path, label], i) => {
          const last = i === parts.length - 1;
          const b = button('fd-crumb' + (last ? ' is-last' : ''), i === 0 && path === '~' ? [glyph('home'), label] : label, null, () => navigate(path));
          if (last) b.setAttribute('aria-current', 'location');
          return i ? [glyph('chevron_right', 'fd-crumb-sep'), b] : [b];
        })
      );
      // A long path keeps its tail in view; the cut head fades out.
      crumbs.classList.remove('is-cut');
      crumbs.classList.toggle('is-cut', crumbs.scrollWidth > crumbs.clientWidth + 1);
    }

    function rowFor(entry, i) {
      const k = K(entry);
      const isSel = state.sel.has(entry.path);
      const cls = 'fd-row' + (isSel ? ' is-selected' : '') + (i === state.cursor ? ' is-cursor' : '') + (entry.fresh ? ' is-fresh' : '');
      let row;
      if (state.view === 'grid') {
        row = h('div', cls.replace('fd-row', 'fd-tile'), [h('span', 'fd-thumb', thumb(entry)), h('span', 'fd-tile-name', entry.name)]);
      } else {
        const icon = glyph(k.g, 'fd-kind');
        icon.style.color = k.tint;
        const where = state.path === 'recent:' || state.path === 'trash:' ? h('span', 'fd-where', parentLabel(entry)) : null;
        row = h('div', cls, [
          icon,
          h('span', 'fd-name', [h('span', 'fd-name-text', entry.name), where]),
          h('span', 'fd-col-size', entry.dir ? `${entry.kids.length} ${entry.kids.length === 1 ? 'item' : 'items'}` : fmtSize(entry.size)),
          h('span', 'fd-col-when', entry.when),
        ]);
      }
      row.id = listbox.id + '-' + i;
      row.setAttribute('role', 'option');
      row.setAttribute('aria-selected', isSel ? 'true' : 'false');
      row.addEventListener('pointerdown', (e) => {
        if (e.button === 2) return;
        e.preventDefault();
        listbox.focus({ preventScroll: true });
        click(i, e);
      });
      row.addEventListener('dblclick', () => openEntry(entry));
      row.addEventListener('contextmenu', (e) => {
        e.preventDefault();
        e.stopPropagation();
        if (!state.sel.has(entry.path)) selectOnly(i);
        state.cursor = i;
        paintSelection();
        openItemMenu(localPoint(el, e), false);
      });
      return row;
    }

    function renderList() {
      const list = entries();
      browse.classList.toggle('is-grid', state.view === 'grid');
      header.hidden = state.view === 'grid';
      header.lastChild.textContent = state.path === 'trash:' ? 'Trashed' : state.path === 'recent:' ? 'Used' : 'Modified';
      listbox.replaceChildren(...list.map(rowFor));
      listbox.setAttribute('aria-label', nameOfPath(state.path) + ', ' + countText());
      empty.replaceChildren();
      if (!list.length) {
        const g = glyph(state.path === 'trash:' ? 'trash' : 'folder', 'fd-empty-g');
        empty.append(g, h('p', null, state.path === 'trash:' ? 'The Trash is empty' : 'This folder is empty'));
      }
      list.forEach((e) => delete e.fresh);
      paintSelection();
    }

    function paintSelection() {
      const rows = Array.from(listbox.children);
      const list = entries();
      rows.forEach((row, i) => {
        const e = list[i];
        if (!e) return;
        const on = state.sel.has(e.path);
        row.classList.toggle('is-selected', on);
        row.classList.toggle('is-cursor', i === state.cursor);
        row.setAttribute('aria-selected', on ? 'true' : 'false');
      });
      if (rows[state.cursor]) {
        listbox.setAttribute('aria-activedescendant', rows[state.cursor].id);
        ensureVisible(listbox, rows[state.cursor]);
      } else listbox.removeAttribute('aria-activedescendant');
      countEl.textContent = countText();
    }

    function renderHints() {
      hintsEl.replaceChildren(
        keycaps(['Space'], 'Quick Look'),
        state.shelfOpen ? keycaps(['Ctrl', 'D'], 'Add to shelf') : keycaps(['Ctrl', 'A'], 'Select all'),
        keycaps(['Ctrl', 'L'], 'Type a path')
      );
    }

    function render() {
      el.classList.toggle('has-shelf', state.shelfOpen);
      el.classList.toggle('is-searching', !!state.search);
      el.classList.toggle('is-scanning', state.scanning);
      renderSidebar();
      renderToolbar();
      renderList();
      renderShelf();
      renderHints();
      renderJobs();
    }

    /* --------------------------------------------------------- selection */

    function selectOnly(i) {
      const e = entries()[i];
      state.sel = new Set(e ? [e.path] : []);
      state.cursor = state.anchor = i;
      paintSelection();
    }
    function click(i, e) {
      const list = entries();
      const entry = list[i];
      if (e.shiftKey) {
        const [a, b] = [Math.min(state.anchor, i), Math.max(state.anchor, i)];
        state.sel = new Set(list.slice(a, b + 1).map((x) => x.path));
        state.cursor = i;
      } else if (e.ctrlKey || e.metaKey) {
        if (state.sel.has(entry.path)) state.sel.delete(entry.path);
        else state.sel.add(entry.path);
        state.cursor = state.anchor = i;
      } else {
        state.sel = new Set([entry.path]);
        state.cursor = state.anchor = i;
      }
      paintSelection();
    }
    function columns() {
      if (state.view !== 'grid') return 1;
      const rows = listbox.children;
      if (!rows.length) return 1;
      const top = rows[0].offsetTop;
      let n = 0;
      while (n < rows.length && rows[n].offsetTop === top) n++;
      return Math.max(1, n);
    }
    function moveCursor(delta, extend) {
      const list = entries();
      if (!list.length) return;
      const i = Math.max(0, Math.min(list.length - 1, state.cursor + delta));
      if (extend) {
        const [a, b] = [Math.min(state.anchor, i), Math.max(state.anchor, i)];
        state.sel = new Set(list.slice(a, b + 1).map((x) => x.path));
        state.cursor = i;
        paintSelection();
      } else selectOnly(i);
    }

    /* ----------------------------------------------------------- opening */

    function openEntry(entry) {
      if (!entry) return;
      if (entry.dir) return navigate(entry.path);
      if (entry.path.startsWith('trash:')) return say(`${entry.name} is in the Trash. Restore it to open it.`);
      say(`${entry.name} opens in ${K(entry).app}, in its own scope, so restarting the island never closes it.`);
    }
    function openLook(i) {
      const list = entries();
      if (!list.length) return;
      const at = i === undefined ? state.cursor : i;
      if (!state.sel.has(list[at].path)) selectOnly(at);
      look.open(list, at);
      say(`Quick Look: ${list[at].name}. The arrow keys go to the next file.`);
    }
    function refocus() {
      if (state.search) state.search.input.focus({ preventScroll: true });
      else if (!state.scanning) listbox.focus({ preventScroll: true });
    }

    /* -------------------------------------------------------- operations */

    function addToShelf(list) {
      let added = 0;
      list.forEach((n) => {
        if (!state.shelf.includes(n)) {
          state.shelf.push(n);
          added++;
        }
      });
      state.shelfOpen = true;
      render();
      say(added ? `Added ${added === 1 ? list[0].name : added + ' files'} to the shelf. It keeps them while you go elsewhere.` : 'Already on the shelf.');
    }
    function toggleShelf(on) {
      state.shelfOpen = on === undefined ? !state.shelfOpen : on;
      render();
      say(state.shelfOpen ? 'The shelf: files collected from anywhere, kept until you clear them.' : 'Shelf put away. It keeps its files.');
    }
    function trash(list) {
      if (!list.length || !canWrite()) return;
      list.forEach((n) => {
        const from = n.parent.path;
        Store.detach(n);
        Store.trash.unshift({ node: n, from });
        state.shelf = state.shelf.filter((s) => s !== n);
      });
      const what = list.length === 1 ? list[0].name : list.length + ' files';
      state.sel = new Set();
      Store.changed();
      runJob({ label: `Moved ${what} to the Trash`, done: true });
      say(`Moved ${what} to the Trash. Restore puts ${list.length === 1 ? 'it' : 'them'} back where ${list.length === 1 ? 'it was' : 'they were'}.`);
    }
    function restore(list) {
      list.forEach((n) => {
        const t = Store.trash.find((x) => x.node === n);
        const dir = Store.get(t.from) || Store.get('~');
        Store.detach(n);
        if (Store.has(dir, n.name)) n.name = Store.freeName(dir, n.name);
        delete n.from;
        Store.put(dir, n);
      });
      Store.changed();
      say(`Restored ${list.length === 1 ? list[0].name : list.length + ' files'} to where ${list.length === 1 ? 'it was' : 'they were'}.`);
    }
    function deleteForever(list) {
      list.forEach((n) => Store.detach(n));
      Store.changed();
      say(`Deleted ${list.length === 1 ? list[0].name : list.length + ' files'} forever.`);
    }
    function confirmEmptyTrash() {
      const n = Store.trash.length;
      if (!n) return;
      sheet(
        'confirm',
        h('div', 'fd-sheet fd-confirm', [
          h('h3', null, 'Empty the Trash?'),
          h('p', null, `${n} ${n === 1 ? 'item' : 'items'} will be deleted forever.`),
          h('div', 'fd-sheet-actions', [
            button('fd-pillbtn', 'Cancel', null, () => closeSheet(true)),
            button('fd-pillbtn is-danger-fill', 'Empty Trash', null, () => {
              Store.trash = [];
              Store.changed();
              closeSheet(true);
              say('The Trash is empty.');
            }),
          ]),
        ])
      );
    }
    function copyPath(list) {
      const paths = list.map((n) => (n.path.startsWith('trash:') ? n.from + '/' + n.name : tidy(n.path)));
      say(`Copied ${paths.length === 1 ? paths[0] : paths.length + ' paths'} to the clipboard.`);
    }

    // Inline rename (RenameField.qml): the stem is selected, Enter keeps.
    function rename(entry) {
      const list = entries();
      const i = list.indexOf(entry);
      const row = listbox.children[i];
      if (!row || !canWrite()) return;
      const field = h('input', 'fd-rename');
      field.value = entry.name;
      field.setAttribute('aria-label', 'New name for ' + entry.name);
      const target = row.querySelector('.fd-name-text, .fd-tile-name');
      target.replaceWith(field);
      const dot = entry.dir ? -1 : entry.name.lastIndexOf('.');
      field.focus({ preventScroll: true });
      field.setSelectionRange(0, dot > 0 ? dot : entry.name.length);
      let done = false;
      const finish = (keep) => {
        if (done) return;
        done = true;
        const name = field.value.trim();
        if (keep && name && name !== entry.name) {
          if (name.includes('/')) say('A name cannot contain a slash.');
          else if (Store.has(entry.parent, name)) say(`There is already a ${name} here.`);
          else {
            const old = entry.name;
            entry.name = name;
            if (!entry.dir) entry.kind = kindOf(name);
            Store.changed();
            state.sel = new Set([entry.path]);
            state.cursor = entries().indexOf(entry);
            say(`Renamed ${old} to ${name}.`);
          }
        }
        render();
        refocus();
      };
      field.addEventListener('keydown', (e) => {
        e.stopPropagation();
        if (e.key === 'Enter') {
          e.preventDefault();
          finish(true);
        } else if (e.key === 'Escape') {
          e.preventDefault();
          finish(false);
        }
      });
      field.addEventListener('blur', () => finish(true));
      field.addEventListener('pointerdown', (e) => e.stopPropagation());
    }
    function newFolder() {
      const dir = Store.get(state.path);
      if (!dir || !dir.dir) return;
      const node = D(Store.has(dir, 'New folder') ? Store.freeName(dir, 'New folder') : 'New folder', [], { when: 'Now', t: ++clock });
      Store.put(dir, node);
      Store.changed();
      state.sel = new Set([node.path]);
      state.cursor = entries().indexOf(node);
      render();
      rename(node);
    }

    /* ---------------------------------------------------------------- jobs */

    // JobStrip.qml: one line per job with a progress bar and Cancel;
    // finished jobs linger a moment, then go.
    function runJob(job) {
      job.id = ++uid;
      job.progress = job.done ? 1 : 0;
      state.jobs.push(job);
      renderJobs();
      if (job.done) setTimeout(() => sweep(job), 2600);
      return job;
    }
    function sweep(job) {
      state.jobs = state.jobs.filter((j) => j !== job);
      renderJobs();
    }
    function renderJobs() {
      jobsEl.replaceChildren(
        ...state.jobs.map((job) => {
          const fill = h('span', 'i-bar-fill');
          fill.style.width = job.progress * 100 + '%';
          const cancel = job.done
            ? glyph('check', 'fd-job-done')
            : button('fd-job-cancel', glyph('close'), 'Cancel ' + job.label, () => {
                job.cancelled = true;
              });
          return h('div', 'fd-job' + (job.done ? ' is-done' : ''), [h('span', 'fd-job-label', job.label), h('span', 'i-bar fd-job-bar', fill), cancel]);
        })
      );
    }
    // Moves (or copies) `list` into `dir` as one job with byte progress.
    // Name clashes stop the job and ask: replace, skip or keep both.
    async function transfer(list, dir, copy) {
      const verb = copy ? 'Copying' : 'Moving';
      const total = list.reduce((n, x) => n + (x.size || 0), 0) || 1;
      const job = runJob({ label: `${verb} ${list.length === 1 ? list[0].name : list.length + ' files'} to ${dir.parent ? dir.name : 'Home'}` });
      let moved = [];
      let done = 0;
      for (const node of list) {
        if (job.cancelled) break;
        let name = node.name;
        const clash = Store.has(dir, name);
        if (clash && clash !== node) {
          const choice = await askConflict(node, clash, dir);
          if (choice === 'skip') continue;
          if (choice === 'both') name = Store.freeName(dir, name);
          if (choice === 'replace') {
            Store.detach(clash);
            state.shelf = state.shelf.filter((s) => s !== clash);
          }
        }
        // Bytes trickle across; a rename within one disk is instant.
        const steps = reduced() ? 1 : 6;
        for (let s = 1; s <= steps && !job.cancelled; s++) {
          await new Promise((r) => setTimeout(r, 90));
          job.progress = Math.min(1, (done + ((node.size || 0) * s) / steps) / total);
          job.label = `${verb} ${list.length === 1 ? node.name : list.length + ' files'}, ${fmtSize(done + ((node.size || 0) * s) / steps)} of ${fmtSize(total)}`;
          renderJobs();
        }
        if (job.cancelled) break;
        done += node.size || 0;
        let placed = node;
        if (copy) placed = Object.assign({}, node, { name, t: ++clock, when: 'Now' });
        else {
          Store.detach(node);
          node.name = name;
        }
        placed.fresh = true;
        Store.put(dir, placed);
        moved.push(placed);
        Store.changed();
      }
      job.done = true;
      job.progress = 1;
      job.label = job.cancelled ? 'Cancelled. What was already done stays done.' : `${copy ? 'Copied' : 'Moved'} ${moved.length} ${moved.length === 1 ? 'file' : 'files'} to ${dir.parent ? dir.name : 'Home'}`;
      renderJobs();
      setTimeout(() => sweep(job), 2600);
      return moved;
    }
    function askConflict(node, clash, dir) {
      return new Promise((resolve) => {
        const pick = (choice) => {
          onSheetDrop = null;
          closeSheet(true);
          resolve(choice);
        };
        const side = (n, label) =>
          h('div', 'fd-clash', [h('span', 'fd-clash-thumb', thumb(n)), h('span', 'fd-clash-text', [h('b', null, label), h('span', null, `${fmtSize(n.size)}, ${n.when}`)])]);
        sheet(
          'conflict',
          h('div', 'fd-sheet fd-conflict', [
            h('h3', null, `${node.name} is already in ${dir.name}`),
            h('p', null, 'Replace the one there, skip this file, or keep both under a new name.'),
            h('div', 'fd-clashes', [side(clash, 'The one in ' + dir.name), side(node, 'The one being moved')]),
            h('div', 'fd-sheet-actions', [
              button('fd-pillbtn', 'Skip', null, () => pick('skip')),
              button('fd-pillbtn', 'Keep both', null, () => pick('both')),
              button('fd-pillbtn is-accent', 'Replace', null, () => pick('replace')),
            ]),
          ]),
          () => pick('skip'),
          () => resolve('skip')
        );
        say(`${node.name} is already in ${dir.name}. Replace it, skip it, or keep both.`);
      });
    }

    /* --------------------------------------------------------------- shelf */

    function renderShelf() {
      shelfEl.hidden = !state.shelfOpen;
      if (!state.shelfOpen) return;
      const n = state.shelf.length;
      const places = new Set(state.shelf.map((x) => (x.parent ? x.parent.path : x.from))).size;
      const here = Store.get(state.path);
      const target = here && here.dir ? here : null;
      const items = state.shelf.map((node) =>
        h('div', 'fd-shelf-item', [
          h('span', 'fd-shelf-thumb', thumb(node)),
          h('span', 'fd-shelf-text', [h('b', null, node.name), h('span', null, 'from ' + parentLabel(node))]),
          button('fd-shelf-x', glyph('close'), 'Remove ' + node.name + ' from the shelf', () => {
            state.shelf = state.shelf.filter((s) => s !== node);
            render();
            say(`${node.name} left the shelf. The file itself stays where it is.`);
          }),
        ])
      );
      const move = button('fd-shelf-move', [glyph('move'), target ? `Move ${n} to ${target.parent ? target.name : 'Home'}` : 'Open a folder to move them'], null, () => shelfTransfer(false));
      move.disabled = !n || !target;
      const copyBtn = button('fd-pillbtn', [glyph('copy'), 'Copy here'], null, () => shelfTransfer(true));
      copyBtn.disabled = !n || !target;
      const printBtn = button('fd-pillbtn', [glyph('printer'), 'Print'], null, () => openPrint(state.shelf.filter((x) => PRINTABLE.has(x.kind))));
      printBtn.disabled = !state.shelf.some((x) => PRINTABLE.has(x.kind));
      const clear = button('fd-shelf-clear', 'Clear shelf', null, () => {
        state.shelf = [];
        render();
        say('Shelf cleared. The files stay where they are.');
      });
      clear.disabled = !n;
      shelfEl.replaceChildren(
        h('div', 'fd-shelf-head', [h('b', null, [glyph('tray_full'), 'Shelf']), button('fd-shelf-x', glyph('close'), 'Put the shelf away', () => toggleShelf(false))]),
        h('p', 'fd-shelf-sub', n ? `${n} ${n === 1 ? 'file' : 'files'} from ${places} ${places === 1 ? 'place' : 'places'}, kept until you clear them` : 'Empty. Ctrl+D adds the selection.'),
        h('div', 'fd-shelf-list', items),
        h('div', 'fd-shelf-actions', [move, h('div', 'fd-shelf-row', [copyBtn, printBtn]), clear])
      );
    }
    async function shelfTransfer(copy) {
      const dir = Store.get(state.path);
      if (!dir || !dir.dir || !state.shelf.length) return;
      const list = state.shelf.slice();
      const from = new Set(list.map((x) => x.parent.path)).size;
      const moved = await transfer(list, dir, copy);
      if (!copy) state.shelf = state.shelf.filter((s) => !moved.includes(s) && s.parent !== dir);
      state.sel = new Set(moved.map((m) => m.path));
      const all = entries();
      state.cursor = Math.max(0, all.findIndex((e) => state.sel.has(e.path)));
      render();
      if (moved.length)
        say(`${copy ? 'Copied' : 'Moved'} ${moved.length} ${moved.length === 1 ? 'file' : 'files'} from ${from > 1 ? from + ' folders' : 'the shelf'} into ${dir.name}, together.`);
    }

    /* ---------------------------------------------------------------- menu */

    let menu = null;
    function closeMenu(focus) {
      if (!menu) return;
      menu = null;
      menuLayer.replaceChildren();
      menuLayer.classList.remove('is-on');
      if (focus !== false) refocus();
    }
    // MenuPanel.qml: rows with a glyph, the label and the shortcut; one
    // level of submenu, opened by hover, Right or Enter.
    function panel(items, onLeave) {
      const box = h('div', 'fd-menu');
      box.setAttribute('role', 'menu');
      const rows = [];
      items.forEach((item) => {
        if (item.sep) return box.append(h('span', 'fd-menu-sep'));
        if (item.title) return box.append(h('span', 'fd-menu-title', item.title));
        const b = h('button', 'fd-menu-row' + (item.danger ? ' is-danger' : '') + (item.badge ? ' has-badge' : ''), [
          glyph(item.g || 'chevron_right', 'fd-menu-g'),
          h('span', 'fd-menu-label', item.label),
          item.sub ? glyph('chevron_right', 'fd-menu-key') : item.badge ? h('span', 'fd-menu-badge', item.badge) : item.key ? h('span', 'fd-menu-key', item.key) : null,
        ]);
        b.type = 'button';
        b.setAttribute('role', 'menuitem');
        if (item.sub) b.setAttribute('aria-haspopup', 'menu');
        b.addEventListener('click', (e) => {
          e.stopPropagation();
          if (item.sub) return openSub(b, item);
          closeMenu(true);
          item.run();
        });
        b.addEventListener('pointerenter', () => {
          b.focus({ preventScroll: true });
          if (item.sub) openSub(b, item);
          else if (menu && menu.sub && box === menu.main) closeSub();
        });
        rows.push(b);
        box.append(b);
      });
      box.addEventListener('keydown', (e) => {
        const i = rows.indexOf(document.activeElement);
        if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
          e.preventDefault();
          rows[(i + (e.key === 'ArrowDown' ? 1 : -1) + rows.length) % rows.length].focus({ preventScroll: true });
        } else if (e.key === 'ArrowRight' && i >= 0 && items.filter((x) => !x.sep && !x.title)[i].sub) {
          e.preventDefault();
          rows[i].click();
          if (menu.sub) menu.sub.querySelector('.fd-menu-row').focus({ preventScroll: true });
        } else if (e.key === 'ArrowLeft' && onLeave) {
          e.preventDefault();
          onLeave();
        } else if (e.key === 'Escape') {
          e.preventDefault();
          e.stopPropagation();
          if (onLeave) onLeave();
          else closeMenu(true);
        }
      });
      return box;
    }
    function place(box, x, y) {
      menuLayer.append(box);
      const W = el.offsetWidth, H = el.offsetHeight;
      const bw = box.offsetWidth, bh = box.offsetHeight;
      box.style.left = Math.max(8, Math.min(x, W - bw - 8)) + 'px';
      box.style.top = Math.max(8, Math.min(y, H - bh - 8)) + 'px';
    }
    function closeSub() {
      if (menu && menu.sub) {
        menu.sub.remove();
        menu.sub = null;
      }
    }
    function openSub(row, item) {
      if (menu.sub && menu.subOf === item) return;
      closeSub();
      const sub = panel(item.sub, () => {
        closeSub();
        row.focus({ preventScroll: true });
      });
      menu.sub = sub;
      menu.subOf = item;
      const r = row.offsetTop + menu.main.offsetTop - 6;
      place(sub, menu.main.offsetLeft + menu.main.offsetWidth - 4, r);
      // No room on the right: open to the left.
      if (sub.offsetLeft < menu.main.offsetLeft + menu.main.offsetWidth - 8) sub.style.left = Math.max(8, menu.main.offsetLeft - sub.offsetWidth + 4) + 'px';
    }
    function showMenu(items, at, keyboard) {
      closeMenu(false);
      const box = panel(items);
      box.tabIndex = -1;
      menu = { main: box, sub: null };
      menuLayer.classList.add('is-on');
      place(box, at.x, at.y);
      if (keyboard) box.querySelector('.fd-menu-row').focus({ preventScroll: true });
      else box.focus({ preventScroll: true });
    }
    function openItemMenu(at, keyboard) {
      const list = targets();
      if (!list.length) return openFolderMenu(at, keyboard);
      const one = list.length === 1 ? list[0] : null;
      if (state.path === 'trash:') {
        return showMenu(
          [
            { g: 'back', label: 'Restore', run: () => restore(list) },
            { sep: true },
            { g: 'trash', label: 'Delete forever', danger: true, key: 'Del', run: () => deleteForever(list) },
          ],
          at,
          keyboard
        );
      }
      const items = [];
      if (one) items.push({ g: 'open', label: 'Open', key: 'Enter', run: () => openEntry(one) });
      if (one && !one.dir) {
        const k = K(one);
        const others = { pdf: ['Text Editor', 'Web Browser'], image: ['GIMP', 'Web Browser'], video: ['Web Browser'], text: ['Web Browser'], sheet: ['Text Editor'] }[one.kind] || ['Text Editor'];
        items.push({
          g: 'link',
          label: 'Open with',
          sub: [
            { title: k.label + ' files' },
            { g: k.g, label: k.app, badge: 'default', run: () => say(`${one.name} opens in ${k.app}.`) },
            ...others.map((app) => ({ g: 'open', label: app, run: () => say(`${one.name} opens in ${app}, just this once.`) })),
          ],
        });
      }
      if (one) items.push({ g: 'eye', label: 'Quick Look', key: 'Space', run: () => openLook() });
      items.push({ sep: true });
      items.push({ g: 'tray_full', label: 'Add to shelf', key: 'Ctrl D', run: () => addToShelf(list) });
      items.push({ g: 'copy', label: list.length === 1 ? 'Copy path' : 'Copy paths', key: 'Ctrl Shift C', run: () => copyPath(list) });
      if (list.some((x) => PRINTABLE.has(x.kind))) items.push({ g: 'printer', label: 'Print', key: 'Ctrl P', run: () => openPrint(list.filter((x) => PRINTABLE.has(x.kind))) });
      if (canWrite()) {
        items.push({ sep: true });
        if (one) items.push({ g: 'rename', label: 'Rename', key: 'F2', run: () => rename(one) });
        items.push({ g: 'trash', label: 'Move to Trash', key: 'Del', danger: true, run: () => trash(list) });
      }
      showMenu(items, at, keyboard);
    }
    function openFolderMenu(at, keyboard) {
      const items = [];
      if (canWrite()) items.push({ g: 'folder', label: 'New folder', key: 'Ctrl Shift N', run: () => newFolder() });
      items.push({ g: 'check', label: 'Select all', key: 'Ctrl A', run: () => selectAll() });
      if (!isVirtual()) items.push({ g: 'copy', label: 'Copy folder path', run: () => say(`Copied ${tidy(state.path)} to the clipboard.`) });
      if (state.path === 'trash:') items.push({ g: 'trash', label: 'Empty Trash', danger: true, run: () => confirmEmptyTrash() });
      showMenu(items, at, keyboard);
    }
    function selectAll() {
      state.sel = new Set(entries().map((e) => e.path));
      paintSelection();
    }

    /* -------------------------------------------------------------- sheets */

    let onSheetEsc = null;
    // Called when a sheet goes away unanswered (another sheet, a demo
    // button), so a job waiting on it is never left hanging.
    let onSheetDrop = null;
    function sheet(name, node, onEsc, onDrop) {
      if (state.sheet) closeSheet(false);
      state.sheet = name;
      onSheetEsc = onEsc || (() => closeSheet(true));
      onSheetDrop = onDrop || null;
      sheetLayer.replaceChildren(node);
      sheetLayer.classList.add('is-on');
      node.setAttribute('role', 'dialog');
      node.setAttribute('aria-modal', 'true');
      node.tabIndex = -1;
      const first = node.querySelector('select') || node.querySelector('input') || node.querySelector('.fd-sheet-actions button:not([disabled])');
      (first || node).focus({ preventScroll: true });
      node.addEventListener('keydown', (e) => {
        if (e.key === 'Escape') {
          e.preventDefault();
          e.stopPropagation();
          onSheetEsc();
        } else if (e.key === 'Tab') {
          // Keep the keyboard inside the sheet.
          const all = Array.from(node.querySelectorAll('button:not([disabled]), input, select')).filter((x) => x.offsetParent);
          if (!all.length) return;
          const i = all.indexOf(document.activeElement);
          if (e.shiftKey && i <= 0) {
            e.preventDefault();
            all[all.length - 1].focus();
          } else if (!e.shiftKey && i === all.length - 1) {
            e.preventDefault();
            all[0].focus();
          }
        }
        e.stopPropagation();
      });
    }
    function closeSheet(focus) {
      if (!state.sheet) return;
      state.sheet = null;
      sheetLayer.replaceChildren();
      sheetLayer.classList.remove('is-on');
      const drop = onSheetDrop;
      onSheetDrop = null;
      if (drop) drop();
      if (focus) refocus();
    }

    /* --------------------------------------------------------------- print */

    // PrintSheet.qml: printers over IPP, what the chosen one supports, one
    // job per file, then each job's state until it ends.
    function openPrint(list) {
      if (!list.length) return say('Pick a PDF, an image or a text file to print.');
      const opt = { printer: 0, copies: 1, range: false, pages: '', color: 'Black and white', sides: 'Two-sided', paper: 'A4', quality: 'Normal' };
      const jobsBox = h('div', 'fd-pjobs');
      const body = h('div', 'fd-print-body');
      const node = h('div', 'fd-sheet fd-print', [
        h('div', 'fd-print-head', [
          glyph('printer', 'fd-print-g'),
          h('h3', null, list.length === 1 ? 'Print ' + list[0].name : `Print ${list.length} files`),
          button('fd-icon', glyph('close'), 'Close', () => closeSheet(true)),
        ]),
        body,
        jobsBox,
      ]);
      const seg = (label, values, key, disabled) => {
        const wrap = h('div', 'fd-segctl');
        wrap.setAttribute('role', 'radiogroup');
        wrap.setAttribute('aria-label', label);
        values.forEach((v) => {
          const b = button('fd-segctl-b', v, null, () => {
            opt[key] = v;
            draw();
          });
          b.setAttribute('role', 'radio');
          b.setAttribute('aria-checked', opt[key] === v ? 'true' : 'false');
          if (disabled && disabled.includes(v)) b.disabled = true;
          wrap.append(b);
        });
        return wrap;
      };
      const row = (label, control) => h('div', 'fd-prow', [h('span', 'fd-prow-label', label), control]);
      function draw() {
        const p = PRINTERS[opt.printer];
        if (!p.color) opt.color = 'Black and white';
        if (!p.duplex) opt.sides = 'One-sided';
        if (!p.paper.includes(opt.paper)) opt.paper = p.paper[0];
        const printer = h('select', 'fd-select');
        printer.setAttribute('aria-label', 'Printer');
        PRINTERS.forEach((x, i) => {
          const o = h('option', null, `${x.name}, ${x.state.toLowerCase()}`);
          o.value = i;
          o.selected = i === opt.printer;
          printer.append(o);
        });
        printer.addEventListener('change', () => {
          opt.printer = Number(printer.value);
          draw();
          body.querySelector('.fd-select').focus({ preventScroll: true });
        });
        const copies = h('div', 'fd-stepper', [
          button('fd-icon', glyph('minus'), 'Fewer copies', () => {
            opt.copies = Math.max(1, opt.copies - 1);
            draw();
          }),
          h('b', null, String(opt.copies)),
          button('fd-icon', glyph('plus'), 'More copies', () => {
            opt.copies = Math.min(99, opt.copies + 1);
            draw();
          }),
        ]);
        const pages = h('div', 'fd-prange', seg('Pages', ['All', 'Range'], 'pagesMode'));
        if (opt.pagesMode === 'Range') {
          const field = h('input', 'fd-field');
          field.placeholder = 'e.g. 1-3, 5';
          field.value = opt.pages;
          field.setAttribute('aria-label', 'Use page numbers like 1-3, 5');
          field.addEventListener('input', () => (opt.pages = field.value));
          pages.append(field);
        }
        const paperSel = h('select', 'fd-select fd-select-sm');
        paperSel.setAttribute('aria-label', 'Paper');
        p.paper.forEach((x) => {
          const o = h('option', null, x);
          o.selected = x === opt.paper;
          paperSel.append(o);
        });
        paperSel.addEventListener('change', () => (opt.paper = paperSel.value));
        body.replaceChildren(
          row('Printer', printer),
          row('Copies', copies),
          row('Pages', pages),
          row('Color', seg('Color', ['Color', 'Black and white'], 'color', p.color ? null : ['Color'])),
          row('Sides', seg('Sides', ['One-sided', 'Two-sided'], 'sides', p.duplex ? null : ['Two-sided'])),
          row('Paper', paperSel),
          row('Quality', seg('Quality', ['Draft', 'Normal', 'High'], 'quality')),
          h('div', 'fd-sheet-actions', [
            button('fd-pillbtn', 'Close', null, () => closeSheet(true)),
            button('fd-pillbtn is-accent', [glyph('printer'), list.length === 1 ? 'Print' : `Print ${list.length}`], null, () => print()),
          ])
        );
      }
      opt.pagesMode = 'All';
      function print() {
        const p = PRINTERS[opt.printer];
        const jobs = list.map((f) => ({ file: f, name: f.name, state: 'Sending', pages: f.pages || 1, page: 0, cancelled: false }));
        const drawJobs = () => {
          jobsBox.replaceChildren(
            h('span', 'fd-pjobs-title', 'Jobs on ' + p.name),
            ...jobs.map((j) => {
              const fill = h('span', 'i-bar-fill');
              const total = j.pages * opt.copies;
              fill.style.width = (j.state === 'Printed' ? 1 : j.page / total) * 100 + '%';
              const live = !['Printed', 'Canceled'].includes(j.state);
              return h('div', 'fd-pjob', [
                glyph(K(j.file).g, 'fd-pjob-g'),
                h('span', 'fd-pjob-text', [h('b', null, j.name), h('span', null, j.state === 'Printing' ? `Printing page ${j.page} of ${total}` : j.state)]),
                h('span', 'i-bar fd-pjob-bar', fill),
                live
                  ? button('fd-pillbtn fd-pillbtn-sm', 'Cancel job', null, () => {
                      j.cancelled = true;
                      j.state = 'Canceled';
                      drawJobs();
                      say(`Canceled ${j.name}.`);
                    })
                  : glyph(j.state === 'Printed' ? 'check' : 'close', 'fd-pjob-end'),
              ]);
            })
          );
        };
        drawJobs();
        say(`Sent to ${p.name} over IPP: ${opt.copies} ${opt.copies === 1 ? 'copy' : 'copies'}, ${opt.color.toLowerCase()}, ${opt.sides.toLowerCase()}, ${opt.paper}.`);
        const tick = (j) => {
          if (j.cancelled || !sheetLayer.contains(jobsBox)) return;
          const total = j.pages * opt.copies;
          if (j.state === 'Sending') j.state = 'Waiting';
          else if (j.state === 'Waiting') j.state = 'Printing';
          else if (j.state === 'Printing') {
            j.page++;
            if (j.page >= total) j.state = 'Printed';
          }
          drawJobs();
          if (j.state === 'Printed') return say(`Printed ${j.name}.`);
          setTimeout(() => tick(j), reduced() ? 300 : 700);
        };
        jobs.forEach((j, i) => setTimeout(() => tick(j), 500 + i * 400));
      }
      draw();
      sheet('print', node);
      say(`Print: ${PRINTERS.length} network printers found, the default first. Options follow what the printer supports.`);
    }

    /* ---------------------------------------------------------------- scan */

    // ScanView.qml: eSCL scanners on the network, driven directly. Settings
    // on the left, the glass on the right: Preview, then pages, saved as one
    // PDF or one image per page.
    let scan = null;
    function openScan() {
      closeSearch(false);
      state.scanning = true;
      const folder = !isVirtual() && Store.get(state.path) && Store.get(state.path).dir ? state.path : '~/Documents';
      scan = { mode: 'Color', dpi: '300', format: 'PDF', name: 'scan_2026-10-05', folder, pages: [], preview: false, busy: '', shown: -1 };
      renderScan();
      render();
      say('Office scanner, found on the network. It speaks eSCL, so there are no drivers to install.');
      scanHost.querySelector('button.is-accent, button').focus({ preventScroll: true });
    }
    function closeScan(focus) {
      if (!state.scanning) return;
      state.scanning = false;
      scan = null;
      scanHost.replaceChildren();
      render();
      if (focus) refocus();
    }
    function renderScan() {
      if (!scan) return;
      const s = scan;
      const seg = (label, values, key) => {
        const wrap = h('div', 'fd-segctl');
        wrap.setAttribute('role', 'radiogroup');
        wrap.setAttribute('aria-label', label);
        values.forEach((v) => {
          const b = button('fd-segctl-b', v, null, () => {
            s[key] = v;
            renderScan();
            scanHost.querySelector(`[aria-label="${label}"] [aria-checked="true"]`).focus({ preventScroll: true });
          });
          b.setAttribute('role', 'radio');
          b.setAttribute('aria-checked', s[key] === v ? 'true' : 'false');
          wrap.append(b);
        });
        return wrap;
      };
      const name = h('input', 'fd-field');
      name.value = s.name;
      name.setAttribute('aria-label', 'Name');
      name.addEventListener('input', () => (s.name = name.value));
      name.addEventListener('keydown', (e) => e.stopPropagation());
      const field = (label, control) => h('label', 'fd-scanfield', [h('span', null, label), control]);
      const settings = h('div', 'fd-scan-set', [
        field('Scanner', h('span', 'fd-scan-dev', [glyph('scanner'), h('span', null, [h('b', null, 'Office scanner'), h('small', null, 'eSCL on the network, ready')])])),
        field('Color', seg('Color', ['Color', 'Gray', 'Black and white'], 'mode')),
        field('Resolution (dpi)', seg('Resolution (dpi)', ['150', '300', '600'], 'dpi')),
        field('Save as', seg('Save as', ['PDF', 'JPEG', 'PNG'], 'format')),
        field('Name', name),
        field('Into', h('span', 'fd-scan-into', [glyph('folder'), tidy(s.folder).replace(/^~\//, '').split('/').join(' / ') || 'Home'])),
      ]);
      const glass = h('div', 'fd-glass' + (s.mode === 'Gray' ? ' is-gray' : s.mode === 'Black and white' ? ' is-bw' : ''));
      if (s.busy) glass.append(h('div', 'fd-glass-busy', [h('span', 'fd-spin'), h('span', null, s.busy)]));
      else if (s.shown >= 0) glass.append(h('div', 'fd-glass-page', [paper('pdf'), h('span', 'fd-glass-tag', 'Page ' + (s.shown + 1))]));
      else if (s.preview) glass.append(h('div', 'fd-glass-page is-preview', [paper('pdf'), h('span', 'fd-glass-tag', 'Preview, 75 dpi')]));
      else glass.append(h('p', 'fd-glass-hint', 'Put the page on the glass, then Preview to see it or Scan to keep it'));
      const strip = h(
        'div',
        'fd-scan-pages',
        s.pages.map((pg, i) => {
          const b = button('fd-scan-page' + (s.shown === i ? ' is-on' : ''), [paper('pdf'), h('span', null, 'Page ' + (i + 1))], 'Show page ' + (i + 1), () => {
            s.shown = i;
            renderScan();
          });
          return b;
        })
      );
      const busy = !!s.busy;
      const previewBtn = button('fd-pillbtn', [glyph('eye'), 'Preview'], null, () => run(true));
      const scanBtn = button('fd-pillbtn is-accent', [glyph('scanner'), s.pages.length ? `Scan page ${s.pages.length + 1}` : 'Scan'], null, () => run(false));
      previewBtn.disabled = scanBtn.disabled = busy;
      const actions = [previewBtn, scanBtn];
      if (s.pages.length) {
        const discard = button('fd-pillbtn', 'Discard', null, () => {
          s.pages = [];
          s.shown = -1;
          renderScan();
          say('Discarded the scanned pages.');
        });
        const saveLabel = s.format === 'PDF' ? `Save ${s.pages.length === 1 ? 'PDF' : s.pages.length + '-page PDF'}` : `Save ${s.pages.length} ${s.pages.length === 1 ? 'image' : 'images'}`;
        const save = button('fd-pillbtn is-accent', saveLabel, null, () => saveScan());
        discard.disabled = save.disabled = busy;
        actions.splice(0, 2, discard, previewBtn, scanBtn, save);
        scanBtn.classList.remove('is-accent');
      }
      scanHost.replaceChildren(
        h('div', 'fd-scan', [
          h('div', 'fd-scan-head', [h('b', null, 'Scan'), button('fd-icon', glyph('close'), 'Close the scanner', () => closeScan(true))]),
          h('div', 'fd-scan-grid', [settings, h('div', 'fd-scan-right', [glass, strip, h('div', 'fd-scan-actions', actions)])]),
        ])
      );
      function run(preview) {
        s.busy = preview ? 'Previewing' : `Scanning page ${s.pages.length + 1}, ${s.dpi} dpi`;
        renderScan();
        say(s.busy + '...');
        setTimeout(() => {
          if (scan !== s) return;
          s.busy = '';
          if (preview) {
            s.preview = true;
            s.shown = -1;
            say('Preview on the glass. Scan keeps the page at full resolution.');
          } else {
            s.pages.push({});
            s.shown = s.pages.length - 1;
            say(`Scanned page ${s.pages.length}. Scan again for the next page, or save.`);
          }
          renderScan();
          const next = scanHost.querySelector('.fd-scan-actions button.is-accent');
          if (next) next.focus({ preventScroll: true });
        }, reduced() ? 200 : preview ? 1000 : 1500);
      }
    }
    function saveScan() {
      const s = scan;
      const dir = Store.get(s.folder);
      const base = (s.name || 'scan').replace(/\//g, '-');
      const made = [];
      if (s.format === 'PDF') {
        const name = Store.has(dir, base + '.pdf') ? Store.freeName(dir, base + '.pdf') : base + '.pdf';
        made.push(F(name, 180 * KB * s.pages.length, 'Now', ++clock, { pages: s.pages.length }));
      } else {
        s.pages.forEach((_, i) => {
          const want = `${base}_${i + 1}.${s.format === 'JPEG' ? 'jpg' : 'png'}`;
          made.push(F(Store.has(dir, want) ? Store.freeName(dir, want) : want, 1.4 * MB, 'Now', ++clock, { scene: 'plan', dims: '2480 x 3508' }));
        });
      }
      made.forEach((m) => {
        m.fresh = true;
        Store.put(dir, m);
      });
      Store.changed();
      const n = s.pages.length;
      closeScan(false);
      navigate(s.folder, { select: made.map((m) => dir.path + '/' + m.name), quiet: true });
      refocus();
      say(`Saved ${made.length === 1 ? made[0].name : made.length + ' images'} (${n} ${n === 1 ? 'page' : 'pages'}) into ${dir.name}.`);
    }

    /* -------------------------------------------------------------- search */

    // SearchPanel.qml: typing anywhere in Files opens it. Names (and, with
    // Inside files, contents) from this folder or all of Home, grouped as
    // Best match, Folders, Files and Inside files. ~ or / starts a path.
    function openSearch(text, focus) {
      if (state.scanning) closeScan(false);
      if (!state.search) {
        const input = h('input', 'fd-sinput');
        input.type = 'text';
        input.spellcheck = false;
        input.autocomplete = 'off';
        input.setAttribute('role', 'combobox');
        input.setAttribute('aria-expanded', 'true');
        const results = h('div', 'fd-sresults');
        results.setAttribute('role', 'listbox');
        results.id = nextId('fd-sres');
        input.setAttribute('aria-controls', results.id);
        const chips = h('div', 'fd-schips');
        const s = { input, results, chips, query: '', scope: isVirtual() ? 'home' : 'folder', inside: false, hits: [], active: 0, inList: false, root: isVirtual() ? '~' : state.path };
        state.search = s;
        searchHost.replaceChildren(
          h('div', 'fd-search', [h('div', 'fd-sfield', [glyph('magnify', 'fd-sfield-g'), input, keycaps(['Esc'], 'Close')]), chips, results])
        );
        input.addEventListener('input', () => {
          s.query = input.value;
          s.active = 0;
          s.inList = false;
          runSearch();
        });
        input.addEventListener('keydown', (e) => searchKey(e));
      }
      const s = state.search;
      s.input.value = text;
      s.query = text;
      s.active = 0;
      render();
      runSearch();
      if (focus !== false) s.input.focus({ preventScroll: true });
      const len = s.input.value.length;
      s.input.setSelectionRange(len, len);
    }
    function closeSearch(focus) {
      if (!state.search) return;
      state.search = null;
      searchHost.replaceChildren();
      render();
      if (focus) refocus();
    }
    function chipsFor(s) {
      const chip = (label, on, run, g) => {
        const b = button('fd-chip' + (on ? ' is-on' : ''), [g ? glyph(g) : null, label], null, () => {
          run();
          runSearch();
          s.input.focus({ preventScroll: true });
        });
        b.setAttribute('aria-pressed', on ? 'true' : 'false');
        return b;
      };
      const here = nameOfPath(s.root);
      s.chips.replaceChildren(
        chip('In ' + (s.root === '~' ? 'Home' : here), s.scope === 'folder', () => (s.scope = 'folder'), 'folder'),
        s.root !== '~' ? chip('All of Home', s.scope === 'home', () => (s.scope = 'home'), 'home') : null,
        chip('Inside files', s.inside, () => (s.inside = !s.inside), 'f_text')
      );
    }
    function runSearch() {
      const s = state.search;
      if (!s) return;
      chipsFor(s);
      s.input.placeholder = 'Find files and folders in ' + (s.scope === 'home' || s.root === '~' ? 'Home' : nameOfPath(s.root));
      const q = s.query.trim();
      const ql = q.toLowerCase();
      const groups = [];
      if (!q) {
        groups.push(['Recent', Store.recent().slice(0, 8).map((n) => ({ node: n }))]);
      } else if (q.startsWith('~') || q.startsWith('/')) {
        const dirs = Array.from(Store.index.values()).filter((n) => n.dir && n.path.toLowerCase().startsWith(ql.replace(/\/$/, '')) && n.path.startsWith('~'));
        groups.push(['Go to', dirs.slice(0, 8).map((n) => ({ node: n, path: true }))]);
      } else {
        const root = s.scope === 'home' ? '~' : s.root;
        const all = Array.from(Store.index.values()).filter((n) => n.path.startsWith(root + '/'));
        const score = (n) => {
          const name = n.name.toLowerCase();
          if (name.startsWith(ql)) return 0;
          if (new RegExp('[\\s_\\-.]' + ql.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')).test(name)) return 1;
          return name.includes(ql) ? 2 : -1;
        };
        const named = all.filter((n) => score(n) >= 0).sort((a, b) => score(a) - score(b) || b.t - a.t);
        const best = named.length && score(named[0]) === 0 ? [named[0]] : [];
        const rest = named.filter((n) => !best.includes(n));
        if (best.length) groups.push(['Best match', best.map((n) => ({ node: n }))]);
        const folders = rest.filter((n) => n.dir);
        const files = rest.filter((n) => !n.dir);
        if (folders.length) groups.push(['Folders', folders.map((n) => ({ node: n }))]);
        if (files.length) groups.push(['Files', files.map((n) => ({ node: n }))]);
        if (s.inside) {
          const inside = [];
          all.forEach((n) => {
            (n.lines || []).forEach((line, i) => {
              if (line.toLowerCase().includes(ql)) inside.push({ node: n, line, at: i + 1 });
            });
          });
          if (inside.length) groups.push(['Inside files', inside]);
        }
      }
      s.hits = groups.flatMap(([, hits]) => hits);
      s.active = Math.min(s.active, Math.max(0, s.hits.length - 1));
      const lit = (text) => {
        if (!ql) return text;
        const i = text.toLowerCase().indexOf(ql);
        if (i < 0) return text;
        return [text.slice(0, i), h('mark', null, text.slice(i, i + q.length)), text.slice(i + q.length)];
      };
      let n = 0;
      s.results.replaceChildren(
        ...groups.flatMap(([title, hits]) => [
          h('span', 'fd-sgroup', title),
          ...hits.map((hit) => {
            const i = n++;
            const node = hit.node;
            const k = K(node);
            const icon = h('span', 'fd-sicon', node.scene ? scene(node.scene) : glyph(k.g));
            if (!node.scene) icon.style.color = k.tint;
            const row = h('div', 'fd-shit' + (i === s.active ? ' is-active' : ''), [
              icon,
              h('span', 'fd-stext', [
                h('span', 'fd-sline1', [h('b', null, hit.path ? tidy(node.path) : lit(node.name)), hit.path ? null : h('span', 'fd-swhere', parentLabel(node))]),
                hit.line !== undefined ? h('span', 'fd-sline2', [h('span', 'fd-sat', 'line ' + hit.at)].concat(lit(hit.line.replace(/^- /, '')))) : null,
              ]),
              h('span', 'fd-swhen', i === s.active ? [hit.path ? 'Go' : node.dir ? 'Open' : 'Show', glyph('enter')] : node.when),
            ]);
            row.id = s.results.id + '-' + i;
            row.setAttribute('role', 'option');
            row.setAttribute('aria-selected', i === s.active ? 'true' : 'false');
            row.addEventListener('pointermove', () => {
              if (s.active !== i) {
                s.active = i;
                runSearch();
              }
            });
            row.addEventListener('click', (e) => {
              e.stopPropagation();
              s.active = i;
              pickHit();
            });
            return row;
          }),
        ])
      );
      if (!s.hits.length) s.results.append(h('p', 'fd-snone', q.startsWith('~') ? 'No folder matches this path' : `Nothing called “${q}” here.${s.inside ? '' : ' Inside files also looks in the text.'}`));
      s.input.setAttribute('aria-activedescendant', s.hits.length ? s.results.id + '-' + s.active : '');
      const act = s.results.querySelector('.is-active');
      if (act) ensureVisible(s.results, act);
    }
    function pickHit() {
      const s = state.search;
      const hit = s.hits[s.active];
      if (!hit) return;
      const node = hit.node;
      if (node.dir) {
        closeSearch(false);
        navigate(node.path);
        refocus();
        return;
      }
      closeSearch(false);
      navigate(node.parent.path, { select: [node.path], quiet: true });
      refocus();
      say(`Showing ${node.name} in ${node.parent.name}${hit.line ? ', found on line ' + hit.at : ''}.`);
    }
    function searchKey(e) {
      const s = state.search;
      if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
        e.preventDefault();
        if (!s.hits.length) return;
        s.active = (s.active + (e.key === 'ArrowDown' ? 1 : -1) + s.hits.length) % s.hits.length;
        s.inList = true;
        runSearch();
      } else if (e.key === 'Enter') {
        e.preventDefault();
        pickHit();
      } else if (e.key === 'Tab' && s.query.trim().startsWith('~') && s.hits.length) {
        e.preventDefault();
        s.input.value = s.query = tidy(s.hits[s.active].node.path) + '/';
        runSearch();
      } else if (e.key === ' ' && s.inList && s.hits[s.active]) {
        e.preventDefault();
        const nodes = s.hits.map((x) => x.node);
        searchLook.open(nodes, s.active);
      } else if (e.key === 'Escape') {
        e.preventDefault();
        e.stopPropagation();
        closeSearch(true);
      }
      e.stopPropagation();
    }
    const searchLook = quickLook(el, {
      arrows: 'vertical',
      onMove: (_, i) => {
        if (state.search) {
          state.search.active = i;
          runSearch();
        }
      },
      onClose: () => state.search && state.search.input.focus({ preventScroll: true }),
      onOpen: (node) => {
        searchLook.close(false);
        const i = state.search.hits.findIndex((x) => x.node === node);
        state.search.active = i;
        pickHit();
      },
    });

    /* ----------------------------------------------------------- path bar */

    // PathBar.qml: Ctrl+L or a double-click turns it into a field. Tab
    // completes a folder, Enter goes, Esc gives up.
    function editPath() {
      if (state.scanning) closeScan(false);
      state.editingPath = true;
      pathInput.value = isVirtual() ? '~/' : tidy(state.path) + '/';
      renderToolbar();
      pathInput.focus({ preventScroll: true });
      pathInput.select();
      say('Type a path. Tab completes a folder, Enter goes there, Esc gives up.');
    }
    function endPath(focus) {
      state.editingPath = false;
      renderToolbar();
      if (focus) refocus();
    }
    pathInput.addEventListener('keydown', (e) => {
      e.stopPropagation();
      if (e.key === 'Escape') {
        e.preventDefault();
        endPath(true);
      } else if (e.key === 'Enter') {
        e.preventDefault();
        let p = pathInput.value.trim().replace(/\/+$/, '') || '~';
        if (p.startsWith('/home/')) p = '~' + p.replace(/^\/home\/[^/]+/, '');
        const node = Store.get(p);
        if (node && node.dir) {
          endPath(false);
          navigate(p);
          refocus();
        } else {
          pathInput.classList.add('is-wrong');
          setTimeout(() => pathInput.classList.remove('is-wrong'), 400);
          say(`No folder at ${p}. Tab completes the folders that are there.`);
        }
      } else if (e.key === 'Tab') {
        e.preventDefault();
        const v = pathInput.value;
        const cut = v.lastIndexOf('/');
        const dir = Store.get(v.slice(0, cut) || '~');
        const stem = v.slice(cut + 1).toLowerCase();
        if (!dir || !dir.dir) return;
        const match = dir.kids.filter((k) => k.dir && k.name.toLowerCase().startsWith(stem));
        if (match.length) pathInput.value = v.slice(0, cut + 1) + match[0].name + '/';
      }
    });
    pathInput.addEventListener('blur', () => state.editingPath && endPath(false));

    /* ---------------------------------------------------------------- keys */

    el.addEventListener('keydown', (e) => {
      if (state.sheet) return;
      if (look.isOpen || searchLook.isOpen) return;
      if (menu) return;
      if (isTyping(e)) return;
      if (handleKey(e)) {
        e.preventDefault();
        e.stopPropagation();
      }
    });
    function handleKey(e) {
      const ctrl = e.ctrlKey || e.metaKey;
      const k = e.key;
      const list = entries();
      if (ctrl && e.shiftKey && (k === 'S' || k === 's')) return toggleShelf(), true;
      if (ctrl && (k === 'l' || k === 'L')) return editPath(), true;
      if (ctrl && (k === 'p' || k === 'P')) return openPrint(targets().filter((x) => PRINTABLE.has(x.kind))), true;
      if (ctrl && (k === 'd' || k === 'D')) return targets().length && addToShelf(targets()), true;
      if (ctrl && (k === 'f' || k === 'F')) return openSearch('', true), true;
      if (ctrl && e.shiftKey && (k === 'N' || k === 'n')) return canWrite() && newFolder(), true;
      if (ctrl && e.shiftKey && (k === 'C' || k === 'c')) return targets().length && copyPath(targets()), true;
      if (ctrl && (k === 'a' || k === 'A')) return selectAll(), true;
      if (e.altKey && k === 'ArrowLeft') return goBack(), true;
      if (e.altKey && k === 'ArrowRight') return goForward(), true;
      if (e.altKey && k === 'ArrowUp') return goUp(), true;
      if (state.scanning) {
        if (k === 'Escape') return closeScan(true), true;
        return false;
      }
      if (state.search) return false;
      if (k === 'Escape') {
        if (state.sel.size > 1) return selectOnly(state.cursor), true;
        if (d.onDismiss) d.onDismiss();
        return true;
      }
      // Typing anywhere searches.
      if (k.length === 1 && k !== ' ' && !ctrl && !e.altKey) return openSearch(k, true), true;
      // The rest moves through the listing; on a button, keys stay its own.
      if (e.target !== listbox) return false;
      const cols = columns();
      if (k === 'ArrowDown') return moveCursor(cols, e.shiftKey), true;
      if (k === 'ArrowUp') return moveCursor(-cols, e.shiftKey), true;
      if (k === 'ArrowRight' && state.view === 'grid') return moveCursor(1, e.shiftKey), true;
      if (k === 'ArrowLeft' && state.view === 'grid') return moveCursor(-1, e.shiftKey), true;
      if (k === 'Home') return moveCursor(-list.length, e.shiftKey), true;
      if (k === 'End') return moveCursor(list.length, e.shiftKey), true;
      if (k === 'Enter') return openEntry(list[state.cursor]), true;
      if (k === ' ') return openLook(), true;
      if (k === 'Backspace') return goBack(), true;
      if (k === 'F2') return list[state.cursor] && rename(list[state.cursor]), true;
      if (k === 'Delete') {
        if (state.path === 'trash:') deleteForever(targets());
        else if (canWrite()) trash(targets());
        else say('Recent lists files where they live. Open their folder to move them to the Trash.');
        return true;
      }
      if (k === 'ContextMenu' || (e.shiftKey && k === 'F10')) {
        const row = listbox.children[state.cursor];
        const r = row ? localRect(el, row) : { x: 360, y: 160, w: 0, h: 0 };
        openItemMenu({ x: r.x + 120, y: r.y + r.h }, true);
        return true;
      }
      return false;
    }

    browse.addEventListener('pointerdown', (e) => {
      if (e.target === browse || e.target === listbox || e.target === empty) {
        state.sel = new Set();
        paintSelection();
        listbox.focus({ preventScroll: true });
      }
    });
    browse.addEventListener('contextmenu', (e) => {
      if (e.target.closest('.fd-row, .fd-tile')) return;
      e.preventDefault();
      state.sel = new Set();
      paintSelection();
      openFolderMenu(localPoint(el, e), false);
    });

    function setView(v) {
      state.view = v;
      renderList();
      renderToolbar();
      say(v === 'grid' ? 'Grid: thumbnails from the freedesktop cache, shared with other file managers.' : 'List: name, size and when it changed.');
      listbox.focus({ preventScroll: true });
    }

    Store.listeners.add(() => {
      if (state.search) runSearch();
    });

    render();

    return {
      el,
      w: 1040,
      h: 680,
      radius: 28,
      focus: refocus,
      // The demo buttons around the stage.
      browse() {
        closeSheet(false);
        look.close(false);
        closeSearch(false);
        closeScan(false);
        closeMenu(false);
        if (state.path !== '~/Documents/Apartment') navigate('~/Documents/Apartment', { quiet: true });
        refocus();
      },
      quickLook(name) {
        this.browse();
        const list = entries();
        const i = Math.max(0, list.findIndex((e) => e.name === name));
        openLook(i);
      },
      search(text, inside) {
        closeSheet(false);
        look.close(false);
        closeScan(false);
        say(inside ? `Searching for “${text}” in names and inside files, from this folder.` : `Searching for “${text}”.`);
        openSearch('', true);
        state.search.inside = !!inside;
        runSearch();
        if (reduced()) {
          state.search.input.value = state.search.query = text;
          runSearch();
          return;
        }
        let i = 0;
        const s = state.search;
        const step = () => {
          if (state.search !== s || i >= text.length) return;
          s.input.value = s.query = text.slice(0, ++i);
          runSearch();
          setTimeout(step, 180);
        };
        setTimeout(step, 300);
      },
      shelf() {
        this.browse();
        toggleShelf(true);
        shelfEl.querySelector('.fd-shelf-move').focus({ preventScroll: true });
      },
      print(name) {
        this.browse();
        const list = entries();
        const i = Math.max(0, list.findIndex((e) => e.name === name));
        selectOnly(i);
        openPrint([list[i]]);
      },
      scan() {
        closeSheet(false);
        look.close(false);
        openScan();
      },
    };
  };

  /* ------------------------------------------------------------ the picker */

  // files/PickBud.qml and PickerTray.qml: a second black body hanging under
  // the WhatsApp pill, joined by a neck with concave fillets. Place chips,
  // one strip of big tiles filtered to what the chat takes, numbered picks,
  // Quick Look on P, Attach.
  function picker(d) {
    const gap = 32, neckWidth = 200, fillet = 16, trayHeight = 230;
    const state = { place: 'recent:', stack: [], filter: true, picks: [], cursor: 0, open: false };
    const PICK_PLACES = [
      ['recent:', 'Recent', 'recent'],
      ['~/Pictures', 'Pictures', 'pictures'],
      ['~/Pictures/Screenshots', 'Screenshots', 'screenshots'],
      ['~/Videos', 'Videos', 'videos'],
      ['~/Downloads', 'Downloads', 'downloads'],
    ];

    const neck = h('div', 'bud-neck', [h('i', 'bud-f bud-f-tl'), h('i', 'bud-f bud-f-tr'), h('i', 'bud-f bud-f-bl'), h('i', 'bud-f bud-f-br'), h('i', 'bud-core')]);
    const chips = h('div', 'bud-chips');
    chips.setAttribute('role', 'toolbar');
    chips.setAttribute('aria-label', 'Places');
    const filterBtn = button('bud-filter', null, null, () => {
      state.filter = !state.filter;
      state.cursor = 0;
      draw();
      say(state.filter ? 'Only what this chat takes: photos and videos.' : 'All files. WhatsApp sends the rest as documents.');
      strip.focus({ preventScroll: true });
    });
    const strip = h('div', 'bud-strip');
    strip.tabIndex = 0;
    strip.setAttribute('role', 'listbox');
    strip.setAttribute('aria-multiselectable', 'true');
    strip.setAttribute('aria-label', 'Files to attach');
    strip.id = nextId('bud-strip');
    strip.addEventListener('wheel', (e) => {
      if (Math.abs(e.deltaY) > Math.abs(e.deltaX)) {
        strip.scrollLeft += e.deltaY;
        e.preventDefault();
      }
    }, { passive: false });
    const hints = h('div', 'bud-hints');
    const count = h('span', 'bud-count');
    const attachBtn = button('bud-attach', null, null, () => attach());
    const cancelHint = keycaps(['Esc'], 'Cancel');
    const body = h('div', 'bud-body', [
      h('div', 'bud-top', [h('b', 'bud-title', 'Attach'), chips, filterBtn]),
      strip,
      h('div', 'bud-foot', [hints, h('div', 'bud-foot-r', [count, cancelHint, attachBtn])]),
    ]);
    body.setAttribute('role', 'dialog');
    body.setAttribute('aria-label', 'Attach files to this chat');
    const el = h('div', 'bud', [neck, body]);
    el.style.width = d.width + 'px';
    el.style.height = gap + trayHeight + 'px';
    el.hidden = true;

    const say = (t) => d.onStatus && d.onStatus(t);
    const spring = new Spring(0, 0.46, 0.7, 0.002);
    const paint = () => {
      const p = Math.max(0, spring.value);
      const nh = Math.max(0, gap * p);
      const r = Math.min(fillet, nh / 2);
      neck.style.height = nh + 'px';
      neck.style.width = neckWidth + 2 * r + 'px';
      neck.style.setProperty('--r', r + 'px');
      body.style.transform = `translateY(${nh - gap}px) scale(${0.94 + 0.06 * Math.min(1, p)})`;
      body.style.opacity = Math.min(1, p * 1.6);
      el.hidden = spring.value < 0.01 && !state.open;
    };
    const animate = () => {
      el.hidden = false;
      if (!spring.moving) return paint();
      Ticker.add((dt) => {
        spring.step(dt);
        paint();
        return spring.moving;
      });
    };

    const accepts = (n) => n.dir || MEDIA.has(n.kind);
    function items() {
      let list;
      const here = state.stack.length ? state.stack[state.stack.length - 1] : state.place;
      if (here === 'recent:') list = Store.files().filter((n) => n.path.startsWith('~'));
      else {
        const node = Store.get(here);
        list = node && node.dir ? node.kids.slice() : [];
      }
      if (state.filter) list = list.filter(accepts);
      // Files newest first, folders after them.
      list.sort((a, b) => (a.dir ? 1 : 0) - (b.dir ? 1 : 0) || b.t - a.t);
      return here === 'recent:' ? list.slice(0, 20) : list;
    }
    function tile(n, i) {
      const order = state.picks.indexOf(n) + 1;
      const t = h('div', 'bud-tile' + (order ? ' is-picked' : '') + (i === state.cursor ? ' is-cursor' : '') + (n.dir ? ' is-folder' : ''));
      t.id = strip.id + '-' + i;
      t.setAttribute('role', 'option');
      t.setAttribute('aria-selected', order ? 'true' : 'false');
      t.setAttribute('aria-label', n.dir ? `${n.name}, folder, ${n.kids.length} items` : n.name + (order ? `, pick ${order}` : ''));
      if (n.dir) t.append(h('span', 'bud-folder', [glyph('folder_open'), h('b', null, n.name), h('span', null, n.kids.length + ' items')]));
      else {
        t.append(h('span', 'bud-thumb', thumb(n)));
        if (!MEDIA.has(n.kind)) t.append(h('span', 'bud-name', n.name));
        t.append(h('span', 'bud-check', order ? String(order) : ''));
      }
      t.addEventListener('pointerdown', (e) => {
        e.preventDefault();
        strip.focus({ preventScroll: true });
      });
      t.addEventListener('click', (e) => {
        e.stopPropagation();
        state.cursor = i;
        if (n.dir) enter(n);
        else toggle(n);
      });
      return t;
    }
    function draw() {
      const list = items();
      state.cursor = Math.min(state.cursor, Math.max(0, list.length - 1));
      const inside = state.stack.length ? Store.get(state.stack[state.stack.length - 1]) : null;
      chips.replaceChildren(
        ...(inside
          ? [button('bud-chip is-on', [glyph('chevron_left'), inside.name], 'Back to ' + nameOfPath(state.place), () => back())]
          : PICK_PLACES.map(([path, label, g]) => {
              const b = button('bud-chip' + (state.place === path ? ' is-on' : ''), [glyph(g), label], null, () => go(path));
              b.setAttribute('aria-pressed', state.place === path ? 'true' : 'false');
              return b;
            }))
      );
      filterBtn.replaceChildren(glyph('filter'), state.filter ? 'Photos and videos' : 'All files');
      filterBtn.setAttribute('aria-pressed', state.filter ? 'true' : 'false');
      filterBtn.setAttribute('aria-label', state.filter ? 'Showing photos and videos, F shows all files' : 'Showing all files, F shows only photos and videos');
      strip.replaceChildren(...list.map(tile));
      if (!list.length) strip.append(h('p', 'bud-none', 'Nothing here this chat can take'));
      const cur = strip.children[state.cursor];
      if (cur && cur.id) {
        strip.setAttribute('aria-activedescendant', cur.id);
        const left = cur.offsetLeft;
        if (left < strip.scrollLeft) strip.scrollLeft = left - 20;
        else if (left + cur.offsetWidth > strip.scrollLeft + strip.clientWidth) strip.scrollLeft = left + cur.offsetWidth - strip.clientWidth + 20;
      }
      const bytes = state.picks.reduce((s, n) => s + n.size, 0);
      count.textContent = state.picks.length ? `${state.picks.length} selected, ${fmtSize(bytes)}` : '';
      attachBtn.replaceChildren(glyph('paperclip'), state.picks.length ? `Attach ${state.picks.length}` : 'Attach');
      attachBtn.disabled = !state.picks.length;
      hints.replaceChildren(
        keycaps(['Left', 'Right'], 'Move'),
        keycaps(['Space'], 'Select'),
        keycaps(['P'], 'Preview'),
        state.stack.length ? keycaps(['Up'], 'Back') : keycaps(['Tab'], 'Places')
      );
    }
    function go(path) {
      state.place = path;
      state.stack = [];
      state.cursor = 0;
      draw();
      strip.focus({ preventScroll: true });
    }
    function enter(n) {
      state.stack.push(n.path);
      state.cursor = 0;
      draw();
      strip.focus({ preventScroll: true });
      say(`${n.name}: folders open in place, the chat stays where it is.`);
    }
    function back() {
      if (!state.stack.length) return;
      const left = state.stack.pop();
      draw();
      state.cursor = Math.max(0, items().findIndex((n) => n.path === left));
      draw();
      strip.focus({ preventScroll: true });
    }
    function toggle(n) {
      const i = state.picks.indexOf(n);
      if (i >= 0) state.picks.splice(i, 1);
      else state.picks.push(n);
      draw();
      if (i < 0) say(`Picked ${n.name} as number ${state.picks.length}. They attach in the order picked.`);
    }
    function attach() {
      if (!state.picks.length) return;
      const picked = state.picks.slice();
      api.close();
      if (d.onAttach) d.onAttach(picked);
    }

    const look = quickLook(d.previewHost(), {
      arrows: 'horizontal',
      closeKey: 'P',
      onMove: (n) => {
        state.cursor = items().indexOf(n);
        draw();
      },
      onClose: () => strip.focus({ preventScroll: true }),
      onOpen: (n) => {
        look.close(true);
        if (!n.dir) toggle(n);
      },
    });

    body.addEventListener('keydown', (e) => {
      if (look.isOpen) return;
      const list = items();
      const n = list[state.cursor];
      const ctrl = e.ctrlKey || e.metaKey;
      let used = true;
      switch (e.key) {
        case 'Escape':
          api.close();
          if (d.onCancel) d.onCancel();
          break;
        case 'ArrowLeft':
          state.cursor = Math.max(0, state.cursor - 1);
          draw();
          break;
        case 'ArrowRight':
          state.cursor = Math.min(list.length - 1, state.cursor + 1);
          draw();
          break;
        case 'Home':
          state.cursor = 0;
          draw();
          break;
        case 'End':
          state.cursor = list.length - 1;
          draw();
          break;
        case ' ':
          if (!n) break;
          if (e.shiftKey) look.open(list, state.cursor);
          else if (n.dir) enter(n);
          else toggle(n);
          break;
        case 'p':
        case 'P':
          if (n) look.open(list, state.cursor);
          break;
        case 'ArrowUp':
        case 'Backspace':
          back();
          break;
        case 'ArrowDown':
          if (n && n.dir) enter(n);
          break;
        case 'Tab': {
          if (state.stack.length) {
            used = false;
            break;
          }
          const i = PICK_PLACES.findIndex(([p]) => p === state.place);
          go(PICK_PLACES[(i + (e.shiftKey ? -1 : 1) + PICK_PLACES.length) % PICK_PLACES.length][0]);
          break;
        }
        case 'f':
        case 'F':
          filterBtn.click();
          break;
        case 'a':
        case 'A':
          if (ctrl) {
            state.picks = list.filter((x) => !x.dir);
            draw();
          } else used = false;
          break;
        case 'Enter':
          if (state.picks.length) attach();
          else if (n && n.dir) enter(n);
          else if (n) {
            toggle(n);
            attach();
          }
          break;
        default:
          used = false;
      }
      if (used) {
        e.preventDefault();
        e.stopPropagation();
      }
    });
    body.addEventListener('click', (e) => e.stopPropagation());

    const api = {
      el,
      get isOpen() {
        return state.open;
      },
      open(focus) {
        if (state.open) return;
        state.open = true;
        state.picks = [];
        state.filter = true;
        state.stack = [];
        state.place = 'recent:';
        state.cursor = 0;
        spring.response = 0.46;
        spring.damping = 0.7;
        spring.set(1);
        draw();
        animate();
        if (focus) strip.focus({ preventScroll: true });
      },
      close() {
        if (!state.open) return;
        state.open = false;
        look.close(false);
        spring.response = 0.32;
        spring.damping = 0.9;
        spring.set(0);
        animate();
      },
      // The scripted demo: moves to the file called `name` and picks it.
      select(name) {
        const list = items();
        const i = list.findIndex((x) => x.name === name);
        if (i < 0) return;
        state.cursor = i;
        if (!state.picks.includes(list[i])) toggle(list[i]);
        else draw();
      },
    };
    paint();
    return api;
  }

  window.Isla.Files = { picker, thumb, Store };
})();
