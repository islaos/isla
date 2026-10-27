// The hero tour: every state in turn, the state buttons and the play toggle.
(function () {
  'use strict';

  const { reduced } = window.Isla;
  const { $, $$, wait, hero } = window.IslaSite;
  const { top, tour } = hero;
  const tourButtons = $$('.tour-states button');
  const tourToggle = $('#tour-toggle');

  // Shows glance `i` of the carousel on the pill (0: Home, the clock).
  hero.glanceTo = (i) => {
    tour.glance = Math.max(0, Math.min(hero.GLANCES.length - 1, i));
    top.show(hero.rowOf(tour.glance));
  };

  function launcherStep(token) {
    const launcher = hero.launcher;
    launcher.setQuery('');
    top.show('launcher');
    (async () => {
      await wait(1200);
      if (token !== tour.token) return;
      launcher.setQuery('s');
      await wait(760);
      if (token === tour.token) launcher.move(1);
    })();
    return 4400;
  }

  // Pages Calendar, Timer and Weather, as a scroll on the pill would.
  function glancesStep(token) {
    const pages = [1, 2, 5];
    pages.forEach((i, n) => setTimeout(() => token === tour.token && hero.glanceTo(i), n * 1400));
    return pages.length * 1400 + 200;
  }

  // The tour, one state after another. Each step returns how long it holds.
  const STEPS = [
    { name: 'compact', run: () => (top.music(false), hero.glanceTo(0), 1600) },
    { name: 'music', run: () => (top.show('compact'), top.music(true), 2400) },
    { name: 'music', run: () => (top.show('peek'), 2400) },
    { name: 'glances', run: glancesStep },
    { name: 'expanded', run: () => (hero.glanceTo(0), top.show('expanded'), 3400) },
    { name: 'notification', run: () => (top.show('notification'), 3800) },
    { name: 'meeting', run: () => (top.show('meeting'), 3000) },
    { name: 'launcher', run: launcherStep },
    { name: 'control', run: () => (top.show('control'), 3400) },
    { name: 'capture', run: () => (top.show('capture'), 3000) },
    { name: 'spotify', run: () => (top.show('spotify'), 3600) },
  ];

  function markState(name) {
    tourButtons.forEach((b) => b.setAttribute('aria-pressed', b.dataset.state === name ? 'true' : 'false'));
  }
  function runStep() {
    clearTimeout(tour.timer);
    if (!tour.playing || tour.mode !== 'hero') return;
    const step = STEPS[tour.step % STEPS.length];
    const token = ++tour.token;
    markState(step.name);
    const hold = step.run(token);
    tour.timer = setTimeout(() => {
      if (token !== tour.token) return;
      tour.step = (tour.step + 1) % STEPS.length;
      runStep();
    }, hold);
  }
  function setPlaying(on) {
    tour.playing = on;
    tourToggle.textContent = on ? 'Pause the tour' : 'Play the tour';
    tourToggle.setAttribute('aria-pressed', on ? 'false' : 'true');
    if (on) runStep();
    else {
      tour.token++;
      clearTimeout(tour.timer);
    }
  }
  function stopTour() {
    if (tour.playing) setPlaying(false);
  }
  function showManual(name) {
    stopTour();
    tour.manual = name;
    markState(name);
    if (name === 'music') {
      hero.glanceTo(0);
      top.music(true);
      return;
    }
    if (name === 'compact') {
      top.music(false);
      hero.glanceTo(0);
      return;
    }
    if (name === 'glances') {
      hero.glanceTo(tour.glance || 1);
      return;
    }
    if (name === 'launcher') {
      hero.launcher.setQuery('');
      top.show('launcher');
      hero.launcher.input.focus({ preventScroll: true });
      return;
    }
    top.show(name);
  }

  Object.assign(hero, { markState, runStep, setPlaying, stopTour, showManual });

  tourButtons.forEach((b) => b.addEventListener('click', () => showManual(b.dataset.state)));
  tourToggle.addEventListener('click', () => setPlaying(!tour.playing));
  setPlaying(tour.playing);
  if (!tour.playing) markState('compact');
  // The closing button: back to the top, the tour playing from its start.
  $('#outro-tour').addEventListener('click', () => {
    tour.step = 0;
    tour.manual = null;
    setPlaying(true);
    window.scrollTo({ top: 0, behavior: reduced() ? 'auto' : 'smooth' });
  });
})();
