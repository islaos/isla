// Explorer demos: the launcher on the desk, its = calculator, : emoji and > clipboard modes in the same field, and Super+V's clipboard history.
(function () {
  'use strict';

  const { h, glyph, G, rv } = window.Isla;
  const X = window.IslaExplorer;

  // LauncherField.qml's placeholders and chips (modes.js).
  const PLACE = 'Search apps and settings, = to calculate, : emoji, > clipboard';
  const PINNED = 'Search the clipboard, Backspace for apps';
  const CHIPS = [['=', 'calc', 'Calculator'], [':', 'emoji', 'Emoji'], ['>', 'clip', 'Clipboard']];
  const quote = (q) => '\u201c' + q + '\u201d';

  const { SUMS, EMOJI, CLIP_LIST } = X.launcherSamples;
  // A sample sum's line and answer; calc.js puts the target after "=".
  function answer(q) {
    const r = SUMS[q.toLowerCase().replace(/\s(to|as)\s/, ' in ').replace(/\s+/g, '')];
    const c = /^(.*\S)\s+(?:to|in|as)\s+\S/.exec(q);
    return r && [(c ? c[1] : q) + ' = ' + r, r];
  }

  const CLIPS = () => CLIP_LIST.map((c) => Object.assign({}, c));
  const line = (c) => (c.pinned ? 'Pinned, ' : '') + (c.at < 60 ? c.at + ' min ago' : Math.floor(c.at / 60) + ' h ago');

  const note = (text) => h('p', 'i-l-empty', text);
  const keys = (list) => h('span', 'xd-keys', list.flatMap(([k, w]) => [h('kbd', null, k), w]));
  const button = (cls, label, content, run) => Object.assign(h('button', cls, content), { type: 'button', title: label, onclick: run });

  // CalcBody, EmojiBody and ClipBody: `act` is Enter, `copy` Shift+Enter.
  const MODES = modes();
  function modes() {
    return {
      calc: {
        list: () => [],
        nodes(L) {
          const a = answer(L.st.query);
          if (!a) return [note(L.st.failed ? 'Nothing to calculate in ' + quote(L.st.query) + '.' : 'Type a sum or a conversion, like 42 km in mi.')];
          return [button('xd-calc', a[0], [glyph('calculator', 'i-accent'), h('b', 'g-tnum', a[0]), keys([['Enter', 'copies the result']])], () => this.act(L))];
        },
        act(L) {
          const a = answer(L.st.query);
          if (a) close(L, `**${a[1]}** is on the clipboard, and the launcher closed.`, a[1]);
        },
      },
      emoji: {
        cols: 8,
        list: (L) => EMOJI.filter((e) => e[1].includes(L.st.query.toLowerCase())),
        nodes(L) {
          const list = this.list(L);
          if (!list.length) return [note('No emoji match ' + quote(L.st.query) + '.')];
          const cells = list.map((e, i) => button(i === L.st.sel ? 'is-on' : '', e[1], e[0], () => pick(L, i)));
          return [h('div', 'xd-emo', cells), h('div', 'xd-foot', [list[L.st.sel][1], keys([['Enter', 'pastes'], ['Shift+Enter', 'copies only']])])];
        },
        act(L, copy) {
          const e = this.list(L)[L.st.sel];
          if (!e) return;
          if (copy) return close(L, `Copied ${e[0]} only: nothing was pasted.`, e[0]);
          close(L, `Pasted ${e[0]} into ${paste(e[0])}, the window that had the keyboard.`, e[0]);
        },
      },
      clip: {
        wrap: true,
        list: (L) => L.st.clips.filter((c) => L.st.query.toLowerCase().split(/\s+/).every((w) => c.title.toLowerCase().includes(w))),
        nodes(L) {
          const list = this.list(L);
          const q = L.st.query;
          const rows = list.length ? list.map((c, i) => clipRow(L, c, i)) : [note(q ? 'Nothing copied matches ' + quote(q) + '.' : 'Copy something and it shows here.')];
          const clear = button('g-pillbtn', '', 'Clear history', () => {
            L.st.clips = L.st.clips.filter((c) => c.pinned);
            render(L);
          });
          const foot = h('div', 'xd-foot', [clear, keys([['Enter', 'paste'], ['Shift+Enter', 'copy'], ['Delete', 'remove']])]);
          return [h('div', null, rows), foot, note('200 items. Copies that apps mark as passwords are skipped.')];
        },
        act(L, copy) {
          const c = this.list(L)[L.st.sel];
          if (!c) return;
          if (copy || c.kind === 'image') return close(L, `Copied **${c.title}** only: nothing was pasted.`);
          close(L, `Pasted **${c.title}** into ${paste(c.title)}, the window that had the keyboard.`);
        },
        del(L) {
          const c = this.list(L)[L.st.sel];
          L.st.clips = L.st.clips.filter((x) => x !== c);
        },
      },
    };
  }

  // ClipRow.qml: mark, copy, line, and Pin and Delete when selected.
  function clipRow(L, c, i) {
    const mark = c.kind === 'colour' ? h('i', 'xd-sw') : glyph({ link: 'link', image: 'f_image' }[c.kind] || 'format_text');
    if (c.kind === 'colour') mark.style.background = c.title;
    const pin = button('xd-ib', c.pinned ? 'Unpin' : 'Pin', glyph('pin'), () => {
      c.pinned = !c.pinned;
      L.st.clips.sort((a, b) => !!b.pinned - !!a.pinned);
      render(L);
    });
    const del = button('xd-ib', 'Delete', glyph('trash'), () => {
      L.st.sel = i;
      MODES.clip.del(L);
      render(L);
    });
    const text = h('span', 'i-cc-heading', [h('b', c.kind === 'code' ? 'xd-mono' : null, c.title), h('span', 'i-dim', line(c))]);
    const row = h('div', 'xd-clip' + (i === L.st.sel ? ' is-on' : ''), [mark, text, pin, del]);
    row.addEventListener('click', (e) => e.target.closest('button') || pick(L, i));
    return row;
  }

  const pick = (L, i) => {
    L.st.sel = i;
    MODES[L.st.mode].act(L);
  };

  // A paste lands in the focused window: Ghostty's prompt takes the text.
  function paste(text) {
    const w = X.win.focused();
    if (!w) return 'no window (the workspace is empty)';
    if (w.body.paste) w.body.paste(text);
    return w.app;
  }
  // The launcher closes; what was copied joins the clipboard history.
  function close(L, text, copied) {
    if (copied) shared.clips.unshift({ kind: 'text', title: copied, at: 0 });
    X.rest();
    X.say(text + ' Tap **Super** to open the launcher again.');
  }

  // modes.js parse(): Super+V's pinned mode takes the whole text.
  function parse(text, pinned) {
    if (pinned) return { mode: pinned, query: text.trim() };
    const t = text.replace(/^\s+/, '');
    const c = CHIPS.find((x) => t.startsWith(x[0]));
    return c ? { mode: c[1], query: t.slice(1).trim() } : { mode: 'apps', query: t.trim() };
  }

  function update(L) {
    const p = parse(L.view.input.value, L.st.pinned);
    if (p.query !== L.st.query || p.mode !== L.st.mode) L.st.sel = 0;
    Object.assign(L.st, p);
    L.view.el.classList.toggle('xd-mode', p.mode !== 'apps');
    L.icon.textContent = G[{ emoji: 'emoticon', clip: 'clipboard' }[p.mode] || 'magnify'];
    L.view.input.placeholder = L.st.pinned ? PINNED : PLACE;
    L.chips.forEach((b, i) => b.setAttribute('aria-pressed', CHIPS[i][1] === p.mode));
    if (p.mode === 'apps' && L.empty.textContent) L.empty.textContent = 'Nothing matches ' + quote(p.query) + '. Start with = to calculate, : for emoji or > for the clipboard.';
    L.ctx.cancel(L.wait);
    L.st.failed = false;
    if (p.mode === 'calc' && p.query && !answer(p.query)) L.wait = L.ctx.later(() => render(L, (L.st.failed = true)), 400);
    render(L);
  }
  function render(L) {
    const m = MODES[L.st.mode];
    const n = m ? m.list(L).length : 0;
    L.st.sel = Math.max(0, Math.min(n - 1, L.st.sel));
    L.body.replaceChildren(...(m ? m.nodes(L) : []));
    L.ctx.island.refit('x-launcher');
  }
  const setText = (L, text) => {
    L.view.setQuery(text);
    update(L);
  };

  function move(L, m, step) {
    const n = m.list(L).length;
    if (n) L.st.sel = m.wrap ? (L.st.sel + step + n) % n : L.st.sel + step;
    render(L);
  }
  function onKey(L, e) {
    const m = MODES[L.st.mode] || {};
    const col = m.cols || 1;
    const step = { ArrowDown: col, ArrowUp: -col, Tab: e.shiftKey ? -1 : 1, ArrowRight: col > 1 && 1, ArrowLeft: col > 1 && -1 }[e.key];
    if (e.key === 'Backspace' && L.st.pinned && !L.view.input.value) update(L, (L.st.pinned = ''));
    else if (!m.act) return;
    else if (step) move(L, m, step);
    else if (e.key === 'Enter') m.act(L, e.shiftKey);
    else if (e.key === 'Delete' && m.del) render(L, m.del(L));
    else return;
    e.preventDefault();
    e.stopPropagation();
  }

  function chip(L, prefix) {
    const p = parse((L.st.pinned ? '>' : '') + L.view.input.value, '');
    L.st.pinned = '';
    setText(L, p.mode === CHIPS.find((c) => c[0] === prefix)[1] ? p.query : prefix + p.query);
    L.view.input.focus({ preventScroll: true });
  }

  // The launcher's apps: the desk's windows (open ones first, as a
  // switcher) and the island's apps.
  function apps() {
    const wins = X.win.list.map((w) => ({ name: w.app, comment: w.open ? 'Workspace ' + w.ws : 'Closed', icon: w.glyph, tone: '#3a4250', open: w.open, win: w.id }));
    const isl = window.IslaApps.list.map((a) => ({ name: a.name, comment: 'In the island, ' + (X.keys.text(a.keys) || 'from the dock'), icon: X.keys.glyphOf(a.id), tone: '#2b5f9e', open: false, app: a.id }));
    return wins.concat(isl);
  }

  function pickApp(app) {
    if (app.app) return X.apps.open(app.app);
    const was = X.win.byId(app.win).open;
    X.rest();
    X.win.open(app.win);
    X.say(was ? `Switched to **${app.name}**: it was open, so no second window.` : `Opened **${app.name}** on workspace ${X.state.ws}.`);
  }

  function build(ctx, start) {
    const view = ctx.island.define('x-launcher', {
      view: 'launcher',
      apps: apps(),
      interactive: true,
      label: 'Search apps and settings',
      placeholder: PLACE,
      onPick: pickApp,
      onDismiss: () => ctx.rest(),
    });
    const L = { ctx, view, start, st: shared, body: rv(h('div', 'xd-lb'), 90, '0.98') };
    L.icon = view.el.querySelector('.i-l-search .ig');
    L.empty = view.el.querySelector('.i-l-empty');
    L.chips = CHIPS.map(([p, , label]) => button('xd-ib', label, p, () => chip(L, p)));
    view.el.classList.add('xd-l');
    view.el.querySelector('.i-l-search').append(...L.chips);
    view.el.append(L.body);
    ctx.on(view.input, 'input', () => update(L));
    ctx.on(view.el, 'keydown', (e) => onKey(L, e), true);
    return L;
  }
  function open(L) {
    L.st.pinned = L.start === 'pin' ? 'clip' : '';
    setText(L, L.st.pinned ? '' : L.start);
    L.ctx.island.show('x-launcher');
    if (!L.ctx.phone) L.view.input.focus({ preventScroll: true });
  }

  // The launcher's state across opens: the clipboard history its > mode and
  // Super+V share.
  const shared = { clips: CLIPS(), sel: 0 };
  const START = { launcher: '', calculator: '=', emoji: ':', clipboard: 'pin' };
  const TRY = {
    launcher: 'Type to search apps, or start with **=**, **:** or **>** (or a chip). Enter opens or switches, Esc closes.',
    calculator: 'Type after the =. It knows a few sums: **12*7**, **2^10**, **15% of 80**, **42 km in mi**. Enter copies.',
    emoji: 'Type a word after the :, like **fire** or **rocket**. Enter pastes into the focused window; Shift+Enter copies only.',
    clipboard: 'Super+V opens it straight away. Enter pastes into the focused window; Pin keeps a copy, Delete removes one.',
  };
  Object.keys(START).forEach((id) =>
    X.view(id, (ctx) => {
      open(build(ctx, START[id]));
      ctx.say(TRY[id]);
    })
  );
})();
