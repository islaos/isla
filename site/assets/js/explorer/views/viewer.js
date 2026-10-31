// Explorer demos: Isla Viewer, the island grown into a viewer of the sample folder's pictures, drawn by Isla Files' pictures.
(function () {
  'use strict';

  const { Views, G, h, glyph, rv } = window.Isla;
  const FX = window.IslaFiles;
  const X = window.IslaExplorer;
  const FOLDER = 'Pictures/Lisbon weekend';
  const MAX = 8; // the port's maxZoom
  const STEP = 1.25;
  const TYPES = { jpg: ['JPEG image', 'JPEG'], mp4: ['MP4 video'] };
  const HINT = 'Sample pictures. **Previous** and **Next**, zoom with the wheel or **+** and **-**, **0** fits, **I** for Info.';
  // The head's other actions (ViewerHead.qml) with their keys; Edit is gone for a video.
  const QUIET = [
    ['copy', 'Copy', 'Ctrl+C', 'copy'],
    ['pen', 'Edit in Annotate', 'E', 'edit'],
    ['folder', 'Show in Isla Files', 'F', 'files'],
    ['trash', 'Move to Trash', 'Delete', 'trash'],
  ];

  // The folder's pictures and videos in Isla Files' order (by name).
  let list = null;
  function entries() {
    if (list) return list;
    const find = (dir, name) => dir.kids.find((k) => k.name === name);
    const dir = FOLDER.split('/').reduce(find, FX.makeTree().home);
    list = dir.kids.slice().sort((a, b) => a.name.localeCompare(b.name, 'en', { numeric: true }));
    return list;
  }
  const sizeOf = (e) => (e.dims ? e.dims.split(' x ').map(Number) : [1920, 1080]);
  const typeOf = (e) => TYPES[e.name.split('.').pop()] || [''];

  // A head or Info button: its glyph (or text), "Title (Key)" as its tooltip.
  function button(cls, face, title, key, run) {
    const b = h(run ? 'button' : 'span', 'x-vw-btn ' + cls, G[face] ? glyph(face) : face);
    b.title = key ? `${title} (${key})` : title;
    b.setAttribute('aria-label', title);
    if (run) {
      b.type = 'button';
      b.addEventListener('click', (e) => (e.stopPropagation(), run()));
    }
    return b;
  }
  const fact = (label, value) => h('span', 'x-vw-fact', [h('small', null, label), h('b', null, value)]);

  // ViewerFrame.qml: padding 16 top, 12 sides and bottom; the head 40; the
  // well 12 under it; Info 320 beside the well. `V` holds the view's parts.
  function build(V) {
    const { api, S } = V;
    const fitB = (V.fitB = button('x-vw-seg', 'Fit', 'Fit', '0', () => api.fit()));
    const oneB = (V.oneB = button('x-vw-seg', '100%', '100%', '1', () => api.actual()));
    V.infoB = button('x-vw-info-b', h('b', null, 'i'), 'Info', 'I', () => api.info(!S.info));
    const zoom = h('span', 'x-vw-zoom', [
      button('', 'minus', 'Zoom out', '-', () => api.step(false)),
      V.readout,
      button('', 'plus', 'Zoom in', '+', () => api.step(true)),
      h('span', 'x-vw-pair', [fitB, oneB]),
    ]);
    const quiet = QUIET.map((a) => button('x-vw-quiet', a[0], a[1], a[2], () => api[a[3]]()));
    const acts = h('span', 'x-vw-acts', [...quiet, V.infoB, h('i', 'x-vw-sep'), button('', 'close', 'Close', 'Esc', V.d.onClose)]);
    const head = h('div', 'x-vw-head', [h('span', 'x-vw-who', [V.icon, h('span', 'x-vw-name', [V.name, V.pos])]), zoom, acts]);
    V.prev = button('x-vw-nav', 'chevron_left', 'Previous', 'Left', () => api.go(S.i - 1));
    V.next = button('x-vw-nav is-next', 'chevron_right', 'Next', 'Right', () => api.go(S.i + 1));
    V.toast = h('div', 'x-vw-toast');
    V.toast.hidden = true;
    V.well = h('div', 'x-vw-well', [V.pic, V.prev, V.next, V.toast]);
    const close = button('', 'close', 'Close Info', 'I', () => api.info(false));
    const info = h('div', 'x-vw-info', [h('div', 'x-vw-ihead', [h('b', null, 'Info'), close]), V.facts]);
    V.el = api.el = h('div', 'x-vw', [rv(head, 60), rv(h('div', 'x-vw-body', [V.well, info]), 100, '0.98')]);
    V.el.tabIndex = -1;
  }

  // The picture at its zoom, fitted 12 in from the well, moved by a drag.
  function paint(V) {
    const { S, d } = V;
    const [iw, ih] = sizeOf(V.all[S.i]);
    const ww = d.w - 24 - (S.info ? 332 : 0);
    const wh = d.h - 80;
    S.fit = Math.min(1, (ww - 24) / iw, (wh - 24) / ih);
    if (S.fitted) S.z = S.fit;
    const pw = iw * S.z;
    const ph = ih * S.z;
    const mx = Math.max(0, (pw - ww) / 2);
    const my = Math.max(0, (ph - wh) / 2);
    S.ox = Math.max(-mx, Math.min(mx, S.ox));
    S.oy = Math.max(-my, Math.min(my, S.oy));
    Object.assign(V.pic.style, { width: pw + 'px', height: ph + 'px', translate: `calc(${S.ox}px - 50%) calc(${S.oy}px - 50%)` });
    V.readout.textContent = Math.round(S.z * 100) + '%';
    V.fitB.classList.toggle('is-on', S.fitted);
    V.oneB.classList.toggle('is-on', Math.round(S.z * 100) === 100);
    V.el.classList.toggle('has-info', S.info);
    V.infoB.classList.toggle('is-on', S.info);
  }

  // A file: its head, its picture fitted, its Info facts.
  function show(V) {
    const { S, all } = V;
    const e = all[S.i];
    const video = e.kind === 'video';
    const [type, format] = typeOf(e);
    V.el.classList.toggle('is-video', video);
    V.icon.replaceChildren(glyph(video ? 'filmstrip' : 'f_image'));
    V.name.textContent = e.name;
    V.pos.textContent = `${S.i + 1} of ${all.length} in ${FOLDER}`;
    V.pic.replaceChildren(FX.thumb(e));
    V.prev.disabled = S.i === 0;
    V.next.disabled = S.i === all.length - 1;
    V.facts.replaceChildren(
      fact('Name', e.name),
      fact('Type', type),
      fact('Size', FX.fmtSize(e.size)),
      ...(video ? [fact('Duration', e.dur)] : [fact('Dimensions', sizeOf(e).join(' \u00d7 ')), fact('Format', format)]),
      fact('Folder', '~/' + FOLDER)
    );
    Object.assign(S, { fitted: true, ox: 0, oy: 0 });
    paint(V);
    if (V.d.say) V.d.say(video ? `**${e.name}** is a video: in Isla it plays here, with its own transport.` : HINT);
  }

  // ViewerToast.qml at the well's foot: "Copied" for 2.6 s, "Moved to Trash"
  // with Undo (Ctrl+Z) for 8 s; a new one replaces it.
  function toast(V, text, undo) {
    V.d.cancel(V.toastT);
    V.undo = undo || null;
    V.toast.replaceChildren(h('span', null, text));
    if (undo) V.toast.prepend(glyph('trash'));
    if (undo) V.toast.append(button('x-vw-undo', ['Undo', h('small', null, 'Ctrl+Z')], 'Undo', 'Ctrl+Z', V.api.undo));
    V.toast.hidden = false;
    V.toastT = V.d.later(() => ((V.toast.hidden = true), (V.undo = null)), undo ? 8000 : 2600);
  }

  // Copy, Edit in Annotate, Show in Isla Files, Move to Trash and its Undo.
  function actions(V) {
    const { S, all, d } = V;
    return {
      copy: () => toast(V, 'Copied'),
      edit: () => all[S.i].kind !== 'video' && d.onPlay('annotate'),
      files: () => d.onPlay('files'),
      trash() {
        const at = S.i;
        toast(V, 'Moved to Trash', { entry: all.splice(at, 1)[0], at });
        if (!all.length) return d.onClose();
        S.i = Math.min(at, all.length - 1);
        show(V);
      },
      // The file back where it was.
      undo() {
        const u = V.undo;
        if (!u) return;
        V.d.cancel(V.toastT);
        V.toast.hidden = true;
        V.undo = null;
        S.i = Math.min(u.at, all.length);
        all.splice(S.i, 0, u.entry);
        show(V);
      },
    };
  }

  // ViewerKeys.qml's keys, the wheel's zoom and a drag to move.
  function input(V) {
    const { api, S, well } = V;
    const KEYS = {
      ArrowLeft: () => api.go(S.i - 1),
      ArrowRight: () => api.go(S.i + 1),
      Home: () => api.go(0),
      End: () => api.go(V.all.length - 1),
      '+': () => api.step(true),
      '=': () => api.step(true),
      '-': () => api.step(false),
      0: api.fit,
      1: api.actual,
      i: () => api.info(!S.info),
      e: api.edit,
      f: api.files,
      Delete: api.trash,
      '^c': api.copy,
      '^z': api.undo,
    };
    V.el.addEventListener('keydown', (e) => {
      const key = (e.ctrlKey || e.metaKey ? '^' : '') + (e.key.length === 1 ? e.key.toLowerCase() : e.key);
      const run = !e.altKey && KEYS[key];
      if (!run) return;
      e.preventDefault();
      run();
    });
    const wheel = (e) => {
      e.preventDefault();
      V.zoomTo(S.z * Math.pow(STEP, -(e.deltaMode ? e.deltaY * 40 : e.deltaY) / 120));
    };
    well.addEventListener('wheel', wheel, { passive: false });
    well.addEventListener('pointerdown', (e) => {
      if (e.target.closest('button') || S.fitted) return;
      const k = V.el.getBoundingClientRect().width / V.d.w;
      const [x0, y0, ox, oy] = [e.clientX, e.clientY, S.ox, S.oy];
      const move = (m) => {
        S.ox = ox + (m.clientX - x0) / k;
        S.oy = oy + (m.clientY - y0) / k;
        paint(V);
      };
      well.setPointerCapture(e.pointerId);
      well.addEventListener('pointermove', move);
      well.addEventListener('pointerup', () => well.removeEventListener('pointermove', move), { once: true });
    });
  }

  // `d`: { w, h, index, say, onClose, onPlay, later, cancel }.
  Views.ex_viewer = (d) => {
    const all = entries().slice();
    const S = { i: d.index || 0, z: 1, fit: 1, fitted: true, info: false, ox: 0, oy: 0 };
    const V = { d, all, S, icon: h('span', 'x-vw-icon'), name: h('b'), pos: h('small'), readout: h('b', 'x-vw-pct') };
    Object.assign(V, { pic: h('div', 'x-vw-pic'), facts: h('div', 'x-vw-facts') });
    // PortMath::stepZoom: steps of 1.25 that stop at fit and at 100%, up to 800%; a video has no zoom.
    V.zoomTo = (z) => {
      if (all[S.i].kind === 'video') return;
      S.z = Math.max(Math.min(S.fit, MAX), Math.min(MAX, z));
      S.fitted = Math.abs(S.z - S.fit) <= S.fit * 1e-4;
      paint(V);
    };
    const api = (V.api = {
      w: d.w,
      h: d.h,
      radius: 34,
      go(i) {
        if (i < 0 || i >= all.length || i === S.i) return;
        S.i = i;
        show(V);
      },
      step(on) {
        let z = on ? S.z * STEP : S.z / STEP;
        for (const stop of [S.fit, 1]) if (on ? S.z < stop && z > stop : S.z > stop && z < stop) z = stop;
        V.zoomTo(z);
      },
      fit: () => ((S.fitted = true), paint(V)),
      actual: () => V.zoomTo(1),
      info: (on) => ((S.info = on), paint(V)),
    });
    Object.assign(api, actions(V));
    build(V);
    input(V);
    show(V);
    return api;
  };

  // Isla Viewer as a desk app: the monitor less 232 a side (at least 480)
  // and 48 below; Edit opens Annotate, Show in Isla Files opens Files.
  Views.app_viewer = (d) => {
    const desk = X.desk;
    const w = desk.phone ? desk.W - 16 : Math.max(480, desk.W - 464);
    const timer = (fn, ms) => setTimeout(fn, ms);
    const onPlay = (id) => (id === 'files' ? X.apps.open('files', { path: FOLDER }) : X.open(id));
    const v = Views.ex_viewer({ w, h: desk.H - 48, index: (d.open && d.open.index) || 2, later: timer, cancel: clearTimeout, onPlay, onClose: () => d.onEvent({ type: 'close' }), say: (t) => X.say(t) });
    v.reveal = (target) => v.go(target.index || 0);
    v.refresh = () => {};
    v.focus = () => v.el.focus({ preventScroll: true });
    return v;
  };

  window.IslaApps.register({
    id: 'viewer',
    view: 'app_viewer',
    name: 'Isla Viewer',
    icon: 'assets/img/icons/files.svg',
    keys: [],
    dock: false,
    hint: 'Sample pictures. **Previous** and **Next**, zoom with the wheel or **+** and **-**, **0** fits, **I** for Info, Esc closes.',
  });
})();
