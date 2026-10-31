// Calendar's view state (ViewState.qml): the mode, the day in view, the selection, the right pane, search, and the acts every part calls.
(function () {
  'use strict';

  const D = window.IslaParts.calDates;

  // Is the event on screen in `mode` with `day` in view (the agenda shows 28 days)?
  function inView(mode, day, ev) {
    const d = D.dayStart(ev.start);
    if (mode === 'week') return D.sameDay(D.weekOf(day)[0], D.weekOf(d)[0]);
    if (mode === 'month') return d.getMonth() === day.getMonth() && d.getFullYear() === day.getFullYear();
    return d >= day && d < D.addDays(day, 28);
  }
  function firstOf(store, date) {
    const evs = store.eventsOn(date);
    const ev = evs.filter((x) => !x.allDay)[0] || evs[0];
    return ev ? ev.id : '';
  }

  // Where things are and which way the view moves through days.
  function navActs(v, store, ui) {
    const s = v.state;
    return {
      defaultSelection() {
        const next = D.sameDay(s.day, new Date()) ? store.nextEvent() : null;
        return next ? next.id : firstOf(store, s.day);
      },
      select(id) {
        const ev = id ? store.find(id) : null;
        s.selectedId = ev ? ev.id : '';
        s.pane = 'detail';
        if (ev && !s.searchOpen && !inView(s.mode, s.day, ev)) s.day = D.dayStart(ev.start);
        ui.render();
        if (ev) ui.revealEvent(ev.id);
      },
      setMode(m) {
        v.closeSearch(true);
        s.mode = m;
        if (m !== 'agenda' && s.pane === 'detail') s.selectedId = '';
        else if (m === 'agenda' && !s.selectedId) s.selectedId = v.defaultSelection();
        ui.render();
      },
      setDay(date) {
        s.day = D.dayStart(date);
        if (s.mode === 'agenda') s.selectedId = firstOf(store, s.day) || s.selectedId;
        ui.render();
      },
      step(dir) {
        v.setDay(s.mode === 'month' ? D.monthStart(s.day, dir) : D.addDays(s.day, 7 * dir));
      },
      goToday() {
        s.day = D.dayStart(new Date());
        if (s.mode === 'agenda') s.selectedId = v.defaultSelection();
        ui.render();
      },
      // A day of the month grid opens the agenda there.
      openDay(date) {
        s.mode = 'agenda';
        v.setDay(date);
      },
      // From outside (a banner, the desk): the event's day, selected.
      open(id) {
        const ev = store.find(id);
        if (!ev) return;
        v.closeSearch(true);
        s.day = D.dayStart(ev.start);
        v.select(id);
      },
    };
  }

  // The right pane, search and Esc's layers.
  function paneActs(v, ui) {
    const s = v.state;
    return {
      compose(kind, initial) {
        v.closeSearch(true);
        s.pane = kind;
        ui.openPane(kind, initial || null);
        ui.render();
      },
      closePane() {
        if (s.pane !== 'detail') s.pane = 'detail';
        else if (s.mode !== 'agenda') s.selectedId = '';
        ui.render();
      },
      openSearch() {
        if (!s.searchOpen) {
          s.prevMode = s.mode;
          s.prevSelectedId = s.selectedId;
          s.searchOpen = true;
          s.search = '';
          s.pane = 'detail';
        }
        ui.render();
        ui.focusSearch();
      },
      setSearch(text) {
        s.search = text;
        const first = ui.results()[0];
        s.selectedId = first ? first.id : '';
        ui.render();
      },
      // Leaves search for the previous mode, on the chosen event's day (silent: just leave).
      closeSearch(silent) {
        if (!s.searchOpen) return false;
        s.searchOpen = false;
        s.search = '';
        s.mode = s.prevMode;
        if (silent) return true;
        const picked = s.selectedId && v.store.find(s.selectedId);
        if (picked) s.day = D.dayStart(picked.start);
        else s.selectedId = s.prevSelectedId;
        ui.render();
        return true;
      },
      // Esc: search, pane, else false (the view closes).
      closeTop() {
        if (v.closeSearch(false)) return true;
        if (s.pane !== 'detail' || (s.mode !== 'agenda' && s.selectedId)) {
          v.closePane();
          return true;
        }
        return false;
      },
    };
  }

  function viewState(store, ui) {
    const v = {
      store,
      state: {
        mode: 'agenda', day: D.dayStart(new Date()), selectedId: '', pane: 'detail',
        search: '', searchOpen: false, prevMode: 'agenda', prevSelectedId: '',
      },
      inView,
    };
    Object.assign(v, navActs(v, store, ui), paneActs(v, ui));
    v.state.selectedId = v.defaultSelection();
    return v;
  }

  window.IslaParts.calState = viewState;
})();
