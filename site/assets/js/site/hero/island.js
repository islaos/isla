// The hero island: its states, its fit, and the sections it navigates to.
(function () {
  'use strict';

  const { Island, reduced } = window.Isla;
  const S = window.IslaSite;
  const { $, now, today, TRACKS, NOTES } = S;

  const topHost = $('#topisla');
  const SECTIONS = [
    { id: 'launcher', label: 'Launcher' },
    { id: 'notifications', label: 'Notifications' },
    { id: 'screenshots', label: 'Screenshots' },
    { id: 'music', label: 'Music' },
    { id: 'whatsapp', label: 'WhatsApp' },
    { id: 'files', label: 'Isla Files' },
    { id: 'attach', label: 'Attach in WhatsApp' },
    { id: 'tray', label: 'Tray menus' },
    { id: 'screens', label: 'Every screen' },
    { id: 'theming', label: 'Theming' },
    { id: 'lighter', label: 'Lighter' },
    { id: 'built', label: 'How it is built' },
  ];
  const goTo = (id) => document.getElementById(id).scrollIntoView({ behavior: reduced() ? 'auto' : 'smooth' });

  // In the hero the island is shown large; each state gets the biggest scale
  // that still fits the viewport, so the resting pill stays full size on a
  // phone and only the wide states shrink. As navigation it is life size,
  // unless a phone is narrower than one workspace per section.
  const heroFit = (width) => {
    const w = window.innerWidth;
    if (tour.mode === 'nav') return Math.min(1, (w - 16) / (width + 18));
    const max = w <= 640 ? 1 : w <= 1080 ? 1.15 : 1.3;
    return Math.min(max, (w - 16) / (width + 18));
  };

  const top = new Island(topHost, { fit: heroFit });
  // `timer` holds the pending tour step; tour.js owns the rest.
  const tour = { playing: !reduced(), step: 0, token: 0, hovering: false, mode: 'hero', manual: null, timer: 0 };
  // hero/tour.js adds markState, runStep, setPlaying, stopTour and showManual.
  const hero = { top, topHost, tour, SECTIONS, goTo };

  const LAYOUTS = [
    ['US', 'English (US)'],
    ['BR', 'Portuguese (Brazil)'],
  ];
  let heroLayout = 0;
  hero.nextLayout = () => {
    heroLayout = (heroLayout + 1) % LAYOUTS.length;
    top.views.layout.setLayout(...LAYOUTS[heroLayout]);
  };

  const rest = () => {
    top.show('compact');
    hero.markState('compact');
  };

  function defineStates() {
    top.define('compact', { time: now() });
    top.define('nav', {
      view: 'compact',
      time: now(),
      workspaces: SECTIONS.map((s, i) => ({ label: i + 1, title: s.label })),
      onPick: (i) => goTo(SECTIONS[i].id),
    });
    // The app pills open their own section here, as they open the app there.
    top.define('expanded', {
      time: now(),
      date: today(),
      track: TRACKS.happen,
      onApp: (id) => goTo({ whatsapp: 'whatsapp', spotify: 'music', files: 'files' }[id]),
    });
    top.define('volume', { level: 0.42 });
    top.define('layout', { code: LAYOUTS[0][0], name: LAYOUTS[0][1] });
    top.define('peek', { track: TRACKS.eventually });
    top.define('notification', {
      notification: Object.assign({ waiting: 2, when: 'now' }, NOTES[0]),
      interactive: true,
      onAction: () => {
        hero.stopTour();
        rest();
      },
    });
    hero.launcher = top.define('launcher', {
      apps: S.appList(),
      interactive: true,
      onPick: (app) => {
        rest();
        if (app.open) top.views.compact.strip.setActive(app.ws);
        document.activeElement && document.activeElement.blur();
      },
      onDismiss: rest,
    });
    top.define('spotify', { track: TRACKS.happen });
  }

  defineStates();
  top.show('compact');
  top.settle();
  S.islands.push(top);
  S.hero = hero;
})();
