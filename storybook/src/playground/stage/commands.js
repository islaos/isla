// What a shortcut does, and what Esc closes, read from the stage's live handlers.
export function shortcutRun(live, msend, openApp) {
  return (action) => {
    const open = (patch) => msend({ menu: null, hoverStatus: -1, form: 'minimal', ...patch });
    const v = live.current.m.view;
    if (action === 'launcher')
      return v === 'launcher'
        ? open({ view: 'rest', query: '', sel: 0 })
        : open({ view: 'launcher', query: '', sel: 0 });
    if (action === 'clipboard') return open({ view: 'launcher', query: '>', sel: 0 });
    if (action === 'hub') return open({ view: v === 'hub' ? 'rest' : 'hub' });
    if (action === 'hubOpen') return open({ view: 'hub' });
    if (action === 'control') return openApp('control', 'direct');
    if (action === 'settings') return openApp('settings', 'direct');
    return undefined;
  };
}

// Esc closes one layer: a menu, then the open app's innermost layer, the app, the hub or launcher, a notification.
export function escapeLayer(live) {
  return (e) => {
    const L = live.current;
    if (L.menuOpen) return;
    const view = L.m.view;
    if (view === 'app' && L.def) {
      if (L.def.layered(L.p, L.aAct)) {
        if (L.def.escape) L.def.escape(L.p, L.aAct, e);
        else L.def.keys(L.p, L.aAct)(e);
      } else L.act.back();
    } else if (view === 'hub') L.act.open('rest');
    else if (view === 'launcher') L.act.launcher.close();
    else if (view === 'notif') L.nAct.escape();
    else return;
    e.preventDefault();
  };
}
