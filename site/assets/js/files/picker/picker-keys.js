// Picker keys: the keyboard of the WhatsApp picker as a table from key to action.
/*
 * Each action gets the picker context, the event, the listed entries and
 * the entry under the cursor. An action that returns `false` leaves the
 * key unused, so it is neither prevented nor stopped.
 */
(function () {
  'use strict';

  const moveTo = (c, cursor) => {
    c.state.cursor = cursor;
    c.draw();
  };
  const space = (c, e, list, n) => {
    if (!n) return;
    if (e.shiftKey) c.look.open(list, c.state.cursor);
    else if (n.dir) c.enter(n);
    else c.toggle(n);
  };
  const preview = (c, e, list, n) => {
    if (n) c.look.open(list, c.state.cursor);
  };
  const back = (c) => c.back();
  // Tab walks the place chips; inside a folder it leaves the picker.
  const tab = (c, e) => {
    if (c.state.stack.length) return false;
    const places = c.places;
    const i = places.findIndex(([p]) => p === c.state.place);
    c.go(places[(i + (e.shiftKey ? -1 : 1) + places.length) % places.length][0]);
  };
  const filter = (c) => c.filterBtn.click();
  const selectAll = (c, e, list) => {
    if (!(e.ctrlKey || e.metaKey)) return false;
    c.state.picks = list.filter((x) => !x.dir);
    c.draw();
  };
  const enter = (c, e, list, n) => {
    if (c.state.picks.length) c.attach();
    else if (n && n.dir) c.enter(n);
    else if (n) {
      c.toggle(n);
      c.attach();
    }
  };

  const ACTIONS = {
    Escape: (c) => {
      c.close();
      if (c.d.onCancel) c.d.onCancel();
    },
    ArrowLeft: (c) => moveTo(c, Math.max(0, c.state.cursor - 1)),
    ArrowRight: (c, e, list) => moveTo(c, Math.min(list.length - 1, c.state.cursor + 1)),
    Home: (c) => moveTo(c, 0),
    End: (c, e, list) => moveTo(c, list.length - 1),
    ' ': space,
    p: preview,
    P: preview,
    ArrowUp: back,
    Backspace: back,
    ArrowDown: (c, e, list, n) => {
      if (n && n.dir) c.enter(n);
    },
    Tab: tab,
    f: filter,
    F: filter,
    a: selectAll,
    A: selectAll,
    Enter: enter,
  };

  // The tray's keydown handler. `c` holds the picker's state, look, d,
  // places and filterBtn, and its draw, enter, toggle, back, go, attach
  // and close.
  function pickerKeys(c) {
    return (e) => {
      if (c.look.isOpen) return;
      const action = Object.prototype.hasOwnProperty.call(ACTIONS, e.key) ? ACTIONS[e.key] : null;
      if (!action) return;
      const list = c.items();
      if (action(c, e, list, list[c.state.cursor]) === false) return;
      e.preventDefault();
      e.stopPropagation();
    };
  }

  Object.assign(window.IslaFiles, { pickerKeys });
})();
