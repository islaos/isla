// The desk's resting pill: the deck of glances with its cards, quick actions, bubbles and edit mode, the panel with its dock and tray, and the live clock.
(function () {
  'use strict';

  const { Deck } = window.Isla;
  const S = window.IslaSite;
  const X = window.IslaExplorer;
  const isl = X.island;
  const track = Object.assign({}, S.SAMPLE.song.track);

  // One sample object every glance reads; the desk changes its own copy.
  const data = Object.assign({}, S.SAMPLE, {
    time: S.now(),
    track,
    at: track.pos,
    playing: true,
    upNext: 'Paper Lanterns',
    timer: Object.assign({ running: true }, S.SAMPLE.timer),
    weather: Object.assign({ low: '14\u00b0', high: '22\u00b0', chance: '80%', updated: '12 min ago' }, S.SAMPLE.weather),
    onOpenApp: () => X.apps.open('calendar'),
  });

  // The tray's menus (TrayMenu.qml), as Slack and Spotify publish them.
  const TRAY = {
    slack: [{ label: 'Show Slack', id: 'slack' }, { sep: true }, { label: 'Start at login', check: true }, { sep: true }, { label: 'Quit Slack' }],
    spotify: [{ label: 'Show Spotify', id: 'spotify' }, { label: 'Play or pause', id: 'play' }, { label: 'Next', id: 'next' }, { sep: true }, { label: 'Quit Spotify' }],
  };
  function onMenu(e) {
    if (e.type !== 'run') return;
    const { entry } = e;
    if (entry.check !== undefined) return X.say(`Start at login is ${(entry.check = !entry.check) ? 'on' : 'off'}.`);
    if (entry.id === 'play') return X.music.toggle();
    if (entry.id === 'next') return X.music.next();
    if (entry.id) return X.apps.open(entry.id);
    X.say(`${entry.label}: the app quits itself, the tray loses its icon.`);
  }

  // The panel's tools (PanelTools.qml): each a destination.
  const TOOLS = {
    capture: () => X.open('capture'),
    search: () => X.open('launcher'),
    features: () => (X.pill.closeAll(), X.map.show()),
    settings: () => X.apps.open('settings'),
    power: () => X.open('power-mode', { page: 'power' }),
  };

  // Every registered app in the dock (but `dock: false` ones), with its
  // unread count and its dot.
  const dockApps = () =>
    window.IslaApps.list.filter((app) => app.dock !== false).map((app) => ({
      id: app.id,
      name: app.name,
      src: app.icon,
      shortcut: X.keys.text(app.keys),
      badge: X.notify.unread(app.id),
      running: X.apps.running(app.id),
    }));

  const panel = () => ({
    time: S.now(),
    date: S.today(),
    track,
    music: true,
    temp: data.weather.temp,
    weatherIcon: data.weather.icon,
    dnd: X.state.dnd,
    wifi: X.state.wifi,
    bluetooth: X.state.bluetooth,
    volume: X.state.volume,
    history: X.notify.recent(),
    apps: dockApps(),
    menus: TRAY,
    onMenu,
    onApp: (id) => X.apps.open(id),
    onTool: (id) => TOOLS[id](),
    onStatus: (page) => X.open(page),
    onHistory: (kind) => X.notify.panelAction(kind),
    onHistoryRow: (n) => X.notify.openEntry(n),
  });

  const deck = new Deck(isl, {
    data,
    panel,
    say: (text) => X.say(text),
    maxBubbles: () => (X.desk.phone ? 1 : 2),
  });
  deck.stage = X.desk.screen;

  // A quick action changes the sample object: Do not disturb follows the
  // desk's own state both ways.
  const changed = data.changed;
  data.changed = (kind, said) => {
    changed(kind, said);
    if (!!data.dnd !== X.state.dnd) X.set('dnd', !!data.dnd);
  };

  // The In use dot after the clock while an app records.
  function dot() {
    isl.root.querySelectorAll('.i-c-clock').forEach((c) => c.classList.toggle('ex-inuse', X.state.inuse));
  }
  X.on('state', ({ key, value }) => {
    if (key === 'dnd' && !!data.dnd !== value) {
      data.dnd = value;
      deck.refresh('home');
    }
    if (key === 'inuse') dot();
    if (deck.openKind === 'home') X.pill.refreshPanel();
  });

  // A workspace switch flashes the strip beside the clock for 1.2 s.
  let flashTimer = 0;
  function flash(ws) {
    const shown = isl.current === 'deck' || isl.current === 'x-flash';
    if (!shown || X.current || deck.pager.current.kind !== 'home') return;
    isl.define('x-flash', { view: 'glance_home_flash', time: S.now(), active: ws - 1 });
    isl.show('x-flash');
    clearTimeout(flashTimer);
    flashTimer = setTimeout(() => isl.current === 'x-flash' && deck.showDeck(), 1200);
  }

  X.pill = {
    deck,
    data,
    track,
    flash,
    // Back to the carousel after a surface; a card or the panel closes too.
    rest() {
      deck.menu.close(true);
      if (deck.openKind) deck.openKind = null;
      if (isl.current !== 'deck') deck.showDeck();
      dot();
    },
    closeAll() {
      deck.closeAll();
      deck.bubbles.closeCard();
    },
    refresh(kind) {
      deck.refresh(kind);
      dot();
    },
    refreshPanel() {
      if (deck.openKind === 'home' && !X.current) deck.open('home');
    },
    // Super+I: the panel, as a click on Home.
    togglePanel() {
      if (deck.openKind === 'home') return deck.closeCard();
      X.stop();
      deck.closeAll();
      deck.home();
      deck.open('home');
    },
    // A glance by kind: on the pill, or (with `card`) its card open.
    show(kind, card) {
      X.stop();
      deck.closeAll();
      const i = deck.indexOf(kind);
      if (i < 0) return false;
      deck.pager.jump(i);
      if (card) deck.open(kind);
      return true;
    },
  };

  // The live content: the clock, the timer and the song, a second a second.
  function tick() {
    const t = data.timer;
    if (t.running !== false && !t.done && t.left > 0) {
      t.left -= 1;
      if (!t.left) {
        Object.assign(t, { done: true, running: false });
        X.say(t.label + ' is done: its glance rings. Stop it from the glance or its quick actions.');
        X.pill.show('timer');
      }
      deck.refresh('timer');
    }
    if (data.stopwatch && data.stopwatch.running) {
      data.stopwatch.at += 1;
      deck.refresh('timer');
    }
    if (data.playing !== false) X.music.advance(1);
    const time = S.now();
    if (time !== data.time) {
      data.time = time;
      X.pill.refresh('home');
    }
  }
  X.pill.tick = tick;
})();
