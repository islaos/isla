// Isla's Calendar app in the pill (CalendarView.qml): 1040 by 680, the toolbar, Agenda, Week and Month, the right pane, the status line and the keys.
(function () {
  'use strict';

  const { Views, h, rv } = window.Isla;
  const P = window.IslaParts;
  const K = P.appKit;
  const store = P.calStore;

  // ViewKeys.qml: Esc's layers, 1 2 3, arrows, T, G, / or Ctrl+F, N, E, Del, J.
  function plainKeys(v, ui) {
    return {
      1: () => v.setMode('agenda'), 2: () => v.setMode('week'), 3: () => v.setMode('month'),
      n: () => v.compose('quick'), g: () => ui.jump.open(), t: () => v.goToday(), '/': () => v.openSearch(),
      e: () => v.edit(), delete: () => v.remove(), j: () => { const ev = store.find(v.state.selectedId); if (ev && ev.meetUrl && !ev.allDay) v.join(ev.id); },
      arrowdown: () => stepRow(v, 1), arrowup: () => stepRow(v, -1),
      arrowleft: () => v.state.mode === 'agenda' && v.step(-1), arrowright: () => v.state.mode === 'agenda' && v.step(1),
    };
  }
  // The agenda's Up and Down walk the rows; the pane follows.
  function stepRow(v, dir) {
    const ids = [...v.ui.main.querySelectorAll('.ca-row')].map((r) => r.dataset.id);
    if (!ids.length) return;
    const i = ids.indexOf(v.state.selectedId);
    v.select(ids[Math.max(0, Math.min(ids.length - 1, i + dir))]);
  }

  // Esc closes the innermost layer: the sheet, the jump, search or the pane, then the app.
  function escape(v, ui, emit) {
    if (!(ui.writes.sheet.close() || ui.jump.close() || v.closeTop())) emit('close');
    ui.focusKeys();
  }
  // Ctrl+F searches; Alt+Left and Alt+Right step the view. True when it took the key.
  function chordKey(e, k, v) {
    if ((e.ctrlKey || e.metaKey) && k === 'f') {
      v.openSearch();
      return true;
    }
    if (!e.altKey || (k !== 'arrowleft' && k !== 'arrowright')) return false;
    v.step(k === 'arrowright' ? 1 : -1);
    return true;
  }
  // A field typing, a modifier, an open jump or sheet, or a focused button's own Enter keep the key.
  function keyIsBusy(e, k, ui) {
    if (K.typing(e) || e.ctrlKey || e.metaKey || e.altKey) return true;
    if (!ui.jump.el.hidden || !ui.writes.sheet.el.hidden) return true;
    return !!(e.target.closest && e.target.closest('button')) && (k === 'enter' || k === ' ');
  }

  function bindKeys(el, v, ui, emit) {
    const keys = plainKeys(v, ui);
    el.addEventListener('keydown', (e) => {
      const k = e.key.toLowerCase();
      const run = e.key === 'Escape' ? () => escape(v, ui, emit) : chordKey(e, k, v) ? () => {} : keyIsBusy(e, k, ui) ? null : keys[k];
      if (!run) return;
      e.preventDefault();
      e.stopPropagation();
      run();
    });
  }

  // SidePane.qml: details, quick add or the form; 340 wide, over the month it floats.
  function sidePane(v, ui) {
    const detail = P.calDetail(v);
    const quick = P.calQuick(v);
    const form = P.calForm(v);
    const el = h('aside', 'cp-pane');
    el.setAttribute('aria-label', 'Event');
    ui.openPane = (kind, draft) => (kind === 'quick' ? quick.open() : kind === 'form' ? form.open(draft) : null);
    function render() {
      const s = v.state;
      const shown = s.pane !== 'detail' || s.mode === 'agenda' || s.searchOpen || !!s.selectedId;
      el.classList.toggle('is-open', shown);
      el.classList.toggle('is-floating', s.mode === 'month' && !s.searchOpen);
      const ev = store.find(s.selectedId);
      let node;
      if (s.pane === 'quick') node = quick.el;
      else if (s.pane === 'form') node = form.el;
      else if (ev) {
        detail.render(ev);
        node = detail.el;
      } else node = K.empty({ glyph: 'calendar_blank', title: s.searchOpen ? 'Nothing found' : 'No event selected', text: s.searchOpen ? 'Try another word.' : 'Pick an event to see its details.' });
      if (el.firstChild !== node) el.replaceChildren(node);
    }
    return { el, render };
  }

  // `d.open`: { event } to open; `d.onEvent`: close.
  Views.calendar = (d) => {
    const emit = (type, detail) => d.onEvent && d.onEvent(Object.assign({ type }, detail));
    const ui = { toast: K.toast() };
    const v = P.calState(store, ui);
    v.ui = ui;
    ui.writes = P.calWrites(v, ui);
    Object.assign(v, ui.writes);
    const bar = P.calToolbar.toolbar(v);
    ui.jump = P.calMonth.jump(v);
    v.toggleJump = ui.jump.toggle;
    const modes = { agenda: P.calAgenda.agenda(v), week: P.calWeek(v), month: P.calMonth.month(v), search: P.calAgenda.searchList(v) };
    ui.main = h('section', 'cp-main');
    const pane = sidePane(v, ui);
    const frame = rv(h('div', 'cc-frame', [bar.el, h('div', 'cc-body', [ui.main, pane.el]), P.calToolbar.statusLine()]), 60, '0.97');
    const el = h('div', 'i-view-inner i-cal', [frame, ui.jump.el, ui.writes.sheet.el, ui.toast.el]);
    el.tabIndex = -1;
    el.setAttribute('role', 'application');
    el.setAttribute('aria-label', 'Calendar');
    el.addEventListener('click', () => ui.jump.close());
    ui.focusKeys = () => el.focus({ preventScroll: true });
    v.focusKeys = ui.focusKeys;
    ui.focusSearch = () => bar.focusSearch();
    ui.results = () => store.search(v.state.search);
    v.results = ui.results;
    let shownKind = '';
    ui.render = () => {
      const s = v.state;
      const kind = s.searchOpen ? 'search' : s.mode;
      el.dataset.mode = kind;
      bar.render();
      modes[kind].render();
      if (shownKind !== kind) {
        ui.main.replaceChildren(modes[kind].el);
        shownKind = kind;
      }
      pane.render();
    };
    ui.revealEvent = (id) => {
      const node = ui.main.querySelector(`[data-id="${id}"]`);
      const box = ui.main.querySelector('.ca-list, .cw-scroll');
      if (node && box) K.reveal(box, node, 12);
    };
    bindKeys(el, v, ui, emit);

    const reveal = (target) => target && target.event && v.open(target.event);
    const unwatch = store.watch(() => { if (el.isConnected) ui.render(); });
    ui.render();
    if (d.open) reveal(d.open);
    return { el, w: 1040, h: 680, radius: 28, reveal, refresh: ui.render, focus: ui.focusKeys, destroy: unwatch };
  };
})();
