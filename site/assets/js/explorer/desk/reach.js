// Every feature of Isla's map to a live state of the desk: a surface it opens, a glance it shows, an app or Settings at its page; X.reach(id) gets there.
(function () {
  'use strict';

  const X = window.IslaExplorer;
  const F = window.IslaFeatures;
  const A = window.IslaApps;
  const deck = () => X.pill.deck;

  // A glance on the pill, with what to try.
  const glance = (kind, line, card) => () => {
    X.pill.show(kind, card);
    X.say(line);
  };
  // A glance with its quick actions open, as a right click does.
  const menu = (kind, line) => () => {
    X.pill.show(kind);
    deck().menu.show(kind, null, false);
    X.say(line);
  };
  // A surface under the feature's own caption.
  const open = (sid) => () => X.open(sid, { keep: true });
  // Settings at the feature's page, or (without Settings) what stands in.
  const setting = (fallback) => (id) => {
    if (A.byId.settings) return X.apps.open('settings', { feature: id }, true);
    if (fallback) return fallback(id);
    X.say('Settings is not on this desk yet; in Isla it opens at this page.');
  };
  const app = (fallback) => (id) => (A.byId[id] ? X.apps.open(id) : fallback ? fallback(id) : X.say('That app is not on this desk yet.'));

  const REACH = {
    panel: () => {
      X.stop();
      deck().closeAll();
      deck().home();
      deck().open('home');
      X.say('A click on the pill (or **Super+I**) opens the panel: its dock opens the apps, the camera button Capture.');
    },
    glances: glance('calendar', 'Scroll the pill, drag it sideways, or **Super+Alt+[** and **]**: the glances page by. Click one for its card.'),
    timer: glance('timer', 'The **Timer** glance, its ring emptying. Click it for timer, stopwatch and alarms; right click for its quick actions.'),
    weather: glance('weather', 'The **Weather** glance. Click it for the next hours.'),
    media: glance('media', 'The **Media** glance: what plays now. Click it for the player and what is next.'),
    lyrics: glance('lyrics', 'The **Lyrics** glance: the line playing now, in time with the song. Click it for the lines around it.'),
    'quick-actions': menu('calendar', 'Right click a glance (or **Shift+F10**) for its quick actions. Pick one.'),
    bubbles: menu('timer', 'Pick **Pop out as bubble** (or drag the glance down): it parks beside the pill. **Super+Alt+B** does it too.'),
    dnd: menu('home', "**Do not disturb** is in Home's quick actions, and in the Control center."),
    pin: menu('home', "**Pin expanded pill** is in Home's quick actions: the pill rests showing your modules."),
    edit: () => {
      X.pill.show('home');
      deck().enterEdit('menu');
      X.say('The pill turns into chips: drag to reorder, the eye hides one, **Done** applies.');
    },
    notifications: () => {
      REACH.panel();
      X.say('The history is in the panel, waiting ones in **Pending**. Use **Simulate** above the desk to receive one.');
    },
    'clear-notifications': () => X.notify.clear(),
    features: () => (X.desk.phone ? X.phone.show() : X.map.show()),
    meeting: () => X.open('meeting', { soon: true }),
    calendar: app(glance('calendar', 'The Calendar glance. Click it for today and tomorrow.', true)),
    mail: app(),
    discord: app(),
    telegram: app(),
    settings: app(),
    files: app(),
    spotify: app(),
    whatsapp: app(),
    slack: app(),
    viewer: app(),
    videos: setting(open('wallpaper')),
    workshop: setting(open('wallpaper')),
    wallhaven: setting(open('wallpaper')),
    appearance: setting(open('dark')),
    displays: setting(open('display')),
    night: open('display'),
    awake: open('control'),
    game: open('control'),
    size: () => X.size.show(),
    demo: () => X.demoMode.toggle(),
  };
  ['keyboard', 'location', 'privacy', 'lockidle', 'island', 'mail-notifications', 'keep-open'].forEach((id) => (REACH[id] = setting()));

  // Opens feature `id` live; `how` captions how Isla reaches it.
  X.reach = (id, detail) => {
    const f = F.byId(id);
    if (X.map.open) X.map.close();
    if (REACH[id]) {
      if (f) X.caption.show(f);
      REACH[id](id);
      return true;
    }
    if (X.surfaces[id]) return X.open(id, detail);
    if (f) X.caption.show(f);
    X.say('Not on this desk yet. Its line and keys are as Isla shows them.');
    return false;
  };
  X.reachable = (id) => !!(REACH[id] || X.surfaces[id]);
})();
