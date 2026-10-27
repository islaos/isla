// The hero island: its states, its glances, its fit, and the sections it navigates to.
(function () {
  'use strict';

  const { Island, Glances, reduced } = window.Isla;
  const S = window.IslaSite;
  const { $, now, today, TRACKS, NOTES, SAMPLE } = S;

  const topHost = $('#topisla');
  const SECTIONS = [
    { id: 'glances', label: 'Glances' },
    { id: 'notifications', label: 'Notifications' },
    { id: 'music', label: 'Spotify' },
    { id: 'slack', label: 'Slack' },
    { id: 'whatsapp', label: 'WhatsApp' },
    { id: 'attach', label: 'Attach in WhatsApp' },
    { id: 'files', label: 'Isla Files' },
    { id: 'calendar', label: 'Calendar' },
    { id: 'panel', label: 'The panel' },
    { id: 'control', label: 'Control center' },
    { id: 'launcher', label: 'Launcher' },
    { id: 'capture', label: 'Capture' },
    { id: 'screens', label: 'Every screen' },
    { id: 'wallpaper', label: 'Wallpapers' },
    { id: 'themes', label: 'Themes and sizes' },
    { id: 'shell', label: 'The rest of the shell' },
    { id: 'smooth', label: 'Smoothness' },
    { id: 'lighter', label: 'Lighter' },
    { id: 'built', label: 'How it is built' },
  ];
  const goTo = (id) => document.getElementById(id).scrollIntoView({ behavior: reduced() ? 'auto' : 'smooth' });

  // In the hero the island is shown large; each state gets the biggest scale
  // that still fits the viewport, so the resting pill stays full size on a
  // phone and only the wide states shrink. As navigation it is life size,
  // unless a phone is narrower than one workspace per section.
  const heroScale = (width) => {
    const w = window.innerWidth;
    const max = w <= 640 ? 1 : w <= 1080 ? 1.15 : 1.3;
    return Math.min(max, (w - 16) / (width + 18));
  };
  const heroFit = (width) =>
    tour.mode === 'nav' ? Math.min(1, (window.innerWidth - 16) / (width + 18)) : heroScale(width);

  const top = new Island(topHost, { fit: heroFit });
  // `timer` holds the pending tour step; tour.js owns the rest. `glance` is
  // the index in GLANCES of the glance on the pill (0: Home at rest).
  const tour = { playing: !reduced(), step: 0, token: 0, mode: 'hero', manual: null, timer: 0, glance: 0 };
  // The carousel the hero pages through with the wheel, in the shell's default order.
  const GLANCES = ['home', 'calendar', 'timer', 'media', 'lyrics', 'weather'];
  // hero/tour.js adds markState, runStep, setPlaying, stopTour and showManual;
  // hero/pointer.js pages and opens; hero/bathymetry.js reads heroScale.
  const hero = { top, topHost, tour, SECTIONS, GLANCES, goTo, heroScale };

  // Everything a glance reads, as the stages pass it (samples.js).
  hero.sample = () => Object.assign({}, SAMPLE, { time: now(), track: TRACKS.happen, at: SAMPLE.song.track.pos });
  // The state names of a glance's row and card on this island.
  hero.rowOf = (i) => (i === 0 ? 'compact' : 'g-' + GLANCES[i]);
  hero.cardOf = (i) => (i === 0 ? 'expanded' : 'c-' + GLANCES[i]);

  function defineGlances() {
    const d = hero.sample();
    GLANCES.forEach((kind, i) => {
      if (i === 0) return;
      const g = Glances[kind];
      top.define(hero.rowOf(i), Object.assign({ view: g.row }, d));
      if (g.card) top.define(hero.cardOf(i), Object.assign({ view: g.card }, d));
    });
    // The meeting ten minutes out, as the pill shows it from T-10.
    top.define('meeting', Object.assign({ view: Glances.meeting.row, phase: 'arrive', lead: 582000 }, d));
  }

  const history = SAMPLE.messages.slice(0, 2).map((m, i) => ({
    app: m.app,
    summary: m.from + (m.app === 'slack' ? ' in ' + m.where : ''),
    body: m.text,
    time: i ? '12 min ago' : '2 min ago',
  }));

  function defineStates() {
    top.define('compact', { minimal: true, time: now() });
    top.define('nav', {
      view: 'compact',
      time: now(),
      workspaces: SECTIONS.map((s, i) => ({ label: i + 1, title: s.label })),
      onPick: (i) => goTo(SECTIONS[i].id),
    });
    // The dock's apps open their own section here, as they open the app there.
    top.define('expanded', {
      time: now(),
      date: today(),
      track: TRACKS.happen,
      history,
      onApp: (id) => goTo({ whatsapp: 'whatsapp', slack: 'slack', spotify: 'music', files: 'files' }[id]),
    });
    top.define('peek', { track: TRACKS.eventually });
    top.define('notification', {
      notification: Object.assign({ waiting: 2, when: 'now' }, NOTES[0]),
      interactive: true,
      onAction: () => {
        hero.stopTour();
        hero.rest();
      },
    });
    hero.launcher = top.define('launcher', {
      apps: S.appList(),
      interactive: true,
      onPick: () => {
        hero.rest();
        document.activeElement && document.activeElement.blur();
      },
      onDismiss: () => hero.rest(),
    });
    top.define('spotify', { track: TRACKS.happen });
    top.define('control', {});
    const bar = top.define('capture', { on: (kind, value) => onCaptureBar(bar, kind, value) });
    defineGlances();
  }

  // The hero's Capture bar: Screenshot, Record and the targets move the bar
  // in place; a tool, Options or Record goes to the Capture section, where
  // they work; Close rests the pill.
  function onCaptureBar(bar, kind, value) {
    hero.stopTour();
    if (kind === 'close') return hero.rest();
    if (kind === 'mode') {
      bar.setMode(value);
      return bar.setTarget(value === 'record' ? 'monitor' : 'area');
    }
    if (kind === 'target') return bar.setTarget(value);
    hero.rest();
    goTo('capture');
  }

  hero.rest = () => {
    tour.glance = 0;
    top.show('compact');
    hero.markState('compact');
  };

  defineStates();
  top.show('compact');
  top.settle();
  S.islands.push(top);
  S.hero = hero;
})();
