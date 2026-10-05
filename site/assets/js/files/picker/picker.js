// Picker: the attach tray that buds under the WhatsApp pill, and `Isla.Files`.
(function () {
  'use strict';

  const { glyph, h } = window.Isla;
  const FX = window.IslaFiles;
  const { MEDIA, fmtSize, thumb, Store, nameOfPath, button, keycaps, quickLook, pickerKeys, PICK_PLACES, makeStrip, budMotion } = FX;

  // files/PickBud.qml and PickerTray.qml: a second black body hanging under
  // the WhatsApp pill, joined by a neck with concave fillets. Place chips,
  // one strip of big tiles filtered to what the chat takes, numbered picks,
  // Quick Look on P, Attach.
  function picker(d) {
    const state = { place: 'recent:', stack: [], filter: true, picks: [], cursor: 0, open: false };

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
    const strip = makeStrip();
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
    const { spring, paint, animate } = budMotion(el, neck, body, d, state);

    const say = (t) => d.onStatus && d.onStatus(t);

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
    function drawChips(inside) {
      chips.replaceChildren(
        ...(inside
          ? [button('bud-chip is-on', [glyph('chevron_left'), inside.name], 'Back to ' + nameOfPath(state.place), () => back())]
          : PICK_PLACES.map(([path, label, g]) => {
              const b = button('bud-chip' + (state.place === path ? ' is-on' : ''), [glyph(g), label], null, () => go(path));
              b.setAttribute('aria-pressed', state.place === path ? 'true' : 'false');
              return b;
            }))
      );
    }
    function drawFilter() {
      filterBtn.replaceChildren(glyph('filter'), state.filter ? 'Photos and videos' : 'All files');
      filterBtn.setAttribute('aria-pressed', state.filter ? 'true' : 'false');
      filterBtn.setAttribute('aria-label', state.filter ? 'Showing photos and videos, F shows all files' : 'Showing all files, F shows only photos and videos');
    }
    function scrollToCursor() {
      const cur = strip.children[state.cursor];
      if (cur && cur.id) {
        strip.setAttribute('aria-activedescendant', cur.id);
        const left = cur.offsetLeft;
        if (left < strip.scrollLeft) strip.scrollLeft = left - 20;
        else if (left + cur.offsetWidth > strip.scrollLeft + strip.clientWidth) strip.scrollLeft = left + cur.offsetWidth - strip.clientWidth + 20;
      }
    }
    function drawFoot() {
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
    function draw() {
      const list = items();
      state.cursor = Math.min(state.cursor, Math.max(0, list.length - 1));
      const inside = state.stack.length ? Store.get(state.stack[state.stack.length - 1]) : null;
      drawChips(inside);
      drawFilter();
      strip.replaceChildren(...list.map(tile));
      if (!list.length) strip.append(h('p', 'bud-none', 'Nothing here this chat can take'));
      scrollToCursor();
      drawFoot();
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

    const close = () => api.close();
    body.addEventListener('keydown', pickerKeys({ state, look, d, places: PICK_PLACES, filterBtn, items, draw, enter, toggle, back, go, attach, close }));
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

  Object.assign(FX, { picker });
  window.Isla.Files = { picker, thumb: FX.thumb, Store: FX.Store };
})();
