// The hero tour: every state in turn, the state buttons and the play toggle.
(function () {
  'use strict';

  const { reduced } = window.Isla;
  const { $, $$, wait, hero } = window.IslaSite;
  const { top, tour } = hero;
  const tourButtons = $$('.tour-states button');
  const tourToggle = $('#tour-toggle');

  function launcherStep(token) {
    const launcher = hero.launcher;
    launcher.setQuery('');
    top.show('launcher');
    (async () => {
      await wait(1200);
      for (const ch of 's') {
        if (token !== tour.token) return;
        launcher.setQuery(launcher.input.value + ch);
        await wait(260);
      }
      await wait(500);
      if (token === tour.token) launcher.move(1);
    })();
    return 4400;
  }

  // The tour, one state after another. Each step returns how long it holds.
  const STEPS = [
    { name: 'compact', run: () => (top.music(false), top.show('compact'), 1600) },
    { name: 'music', run: () => (top.show('compact'), top.music(true), 2400) },
    { name: 'music', run: () => (top.show('peek'), 2400) },
    { name: 'expanded', run: () => (top.show('expanded'), 3400) },
    {
      name: 'volume',
      run: () => {
        top.views.volume.setLevel(0.42);
        top.show('volume');
        setTimeout(() => tour.mode === 'hero' && top.views.volume.setLevel(0.7), 700);
        return 2400;
      },
    },
    { name: 'layout', run: () => (hero.nextLayout(), top.show('layout'), 2000) },
    { name: 'notification', run: () => (top.show('notification'), 3800) },
    { name: 'launcher', run: launcherStep },
    { name: 'spotify', run: () => (top.show('spotify'), 3600) },
  ];

  function markState(name) {
    tourButtons.forEach((b) => b.setAttribute('aria-pressed', b.dataset.state === name ? 'true' : 'false'));
  }
  function runStep() {
    clearTimeout(tour.timer);
    if (!tour.playing || tour.hovering || tour.mode !== 'hero') return;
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
      top.show('compact');
      top.music(true);
      return;
    }
    if (name === 'compact') top.music(false);
    if (name === 'layout') hero.nextLayout();
    if (name === 'volume') {
      top.views.volume.setLevel(0.42);
      top.show('volume');
      setTimeout(() => top.views.volume.setLevel(0.7), reduced() ? 0 : 500);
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
