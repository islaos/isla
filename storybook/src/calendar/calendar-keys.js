// The Calendar app's keyboard: N new, T today, 1 2 3 the views, E edit, Delete delete, J join and Escape closing one layer at a time.

const typing = (e) => ['INPUT', 'TEXTAREA'].includes(e.target.tagName);

// Escape closes the open event first, then clears the search, then the
// app; the rest pill and a running call ignore it. The dialogs and the
// menu handle their own Escape.
function escape(st, act) {
  if (st.compose || st.menu) return;
  if (st.view === 'app' && st.selected) act.close();
  else if (st.view === 'app' && st.search) act.search('');
  else if (!['rest', 'call'].includes(st.view)) act.dismiss();
}

// The app's letter keys; the event keys need a selected event.
function appKeys(st, act) {
  const keys = {
    n: act.compose,
    t: act.today,
    1: () => act.mode('agenda'),
    2: () => act.mode('week'),
    3: () => act.mode('month'),
  };
  if (!st.selected) return keys;
  return { ...keys, e: act.edit, Delete: act.remove, Backspace: act.remove, j: act.join };
}

// `st` the state now, `act` from calendarAct. Escape is left to the
// scrim and the menu while they are open, so one press closes one layer.
export function calendarKeys(st, act) {
  return (e) => {
    if (e.ctrlKey || e.metaKey || e.altKey) return;
    if (e.key === 'Escape') return escape(st, act);
    const idle = !typing(e) && st.view === 'app' && !st.compose && !st.menu;
    const run = idle && appKeys(st, act)[e.key];
    if (!run) return;
    e.preventDefault();
    run();
  };
}
