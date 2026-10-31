// The desk's island apps: any app in IslaApps opens by growing the pill into its view, keeps its state while closed, and its events reach the desk.
(function () {
  'use strict';

  const X = window.IslaExplorer;
  const F = window.IslaFeatures;
  const A = window.IslaApps;
  const isl = X.island;
  const running = new Set();
  const surface = (id) => 'app:' + id;
  const viewName = (id) => 'x-app-' + id;

  // What a view tells the desk (the Contract's events), and the narration
  // an app may add for its own events (`app.say(event)`).
  function onEvent(app, e) {
    if (e.type === 'theme') return X.set('dark', !!e.dark);
    if (e.type === 'wallpaper') return X.wall.set(e.name);
    if (e.type === 'open-app') return X.apps.open(e.id, e.target);
    if (e.type === 'close') return X.isOpen(surface(app.id)) && X.rest();
    if (e.type === 'feature') return X.reach(e.id);
    const said = app.say && app.say(e);
    if (said) X.say(said);
  }

  // The first open builds the view (`app.view`, else Isla.Views[id]) at
  // `target`; later ones reveal there or redraw from the app's data.
  function make(app) {
    return (ctx) => {
      const name = viewName(app.id);
      const target = ctx.detail.target || null;
      let v = isl.views[name];
      if (!v) v = isl.define(name, { view: app.view || app.id, open: target, onEvent: (e) => onEvent(app, e) });
      else if (target && v.reveal) v.reveal(target);
      else if (v.refresh) v.refresh();
      X.grow(ctx, name, null);
      running.add(app.id);
      if (!ctx.phone && v.focus) ctx.later(() => v.focus(), 60);
      X.say(app.hint || `${app.name}, grown out of the pill. ${X.keys.text(app.keys) || 'Esc'} again tucks it away.`);
      return { escape: () => !!(v.escape && v.escape()) };
    };
  }

  function ensure(app) {
    const id = surface(app.id);
    if (!X.surfaces[id]) {
      const f = F.byId(app.id);
      X.view(id, make(app), f || { name: app.name, line: '', keys: [] });
    }
    return id;
  }

  X.apps = {
    // Opens app `id` at `target` (a message, a page), or tucks it away when
    // it is open with nothing to reveal: its keys toggle it, as in the shell.
    open(id, target, keep) {
      const app = A.byId[id];
      if (!app) {
        X.say('That app is not on this desk.');
        return false;
      }
      const s = ensure(app);
      if (X.isOpen(s) && target) {
        const v = isl.views[viewName(id)];
        if (v && v.reveal) v.reveal(target);
        return true;
      }
      return X.open(s, { target, keep });
    },
    toggle(id) {
      if (X.isOpen(surface(id))) return X.rest();
      return X.apps.open(id);
    },
    isOpen: (id) => X.isOpen(surface(id)),
    running: (id) => running.has(id),
    // Redraws an app's view (open or kept) after its data changed.
    refresh(id) {
      const v = isl.views[viewName(id)];
      if (v && v.refresh) v.refresh();
    },
    // Every app with a launcher entry: the registered ones.
    list: () => A.list,
  };
})();
