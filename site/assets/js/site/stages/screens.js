// The screens stage: two monitors resting as a clock, the pinned expanded pill, workspace flashes and layouts.
(function () {
  'use strict';

  const { Island, reduced } = window.Isla;
  const { $, $$, now, TRACKS, SAMPLE, stages, islands, onceVisible } = window.IslaSite;
  const pinBtn = $('#screens-pin');
  const pinLabel = $('#screens-pin-label');
  const wsBtn = $('#screens-workspace');
  const layoutBtn = $('#screens-layout');
  const status = $('#screens-status');
  const stage = $('.stage-screens');

  // Each monitor carries its own island and its own workspaces. Both share
  // one scale, the largest at which the expanded pill fits the narrower screen.
  const pills = [];
  const make = (id, workspaces) => {
    const host = document.getElementById(id);
    const screen = host.closest('.screen');
    const island = new Island(host, { scale: 1 });
    const items = workspaces.map((n) => ({ label: n }));
    const d = Object.assign({}, SAMPLE, { time: now(), track: TRACKS.happen, workspaces: items, active: 0 });
    island.define('compact', { minimal: true, time: now(), music: true, track: TRACKS.happen });
    island.define('expanded', Object.assign({ view: 'glance_home_expanded' }, d));
    island.define('flash', Object.assign({ view: 'glance_home_flash' }, d));
    island.show('compact');
    pills.push({ island, screen });
    islands.push(island);
    return island;
  };
  const a = make('isla-screen-a', [1, 2, 3, 4]);
  const b = make('isla-screen-b', [5, 6]);
  const fitPills = () => {
    const widest = (island) => Math.max(island.views.expanded.width, island.views.flash.width);
    const s = Math.min(0.8, ...pills.map(({ island, screen }) => (screen.clientWidth - 24) / (widest(island) + 18)));
    pills.forEach(({ island }) => {
      island.setScale(Math.max(0.4, s));
      island.settle();
    });
  };
  fitPills();
  stages.push(fitPills);
  // After the page-wide remeasure, which runs on the same promise later.
  document.fonts.ready.then(() => requestAnimationFrame(fitPills));

  const LAYOUTS = [
    ['US', 'English (US)'],
    ['BR', 'Portuguese (Brazil)'],
  ];
  let layout = 0;
  let pinned = false;
  let workspace = 0;
  let back = 0;
  const layoutView = a.define('layout', { code: LAYOUTS[0][0], name: LAYOUTS[0][1] });
  const rest = () => (pinned ? 'expanded' : 'compact');
  // A transient state on screen A (the flash, the layout), then its rest form.
  const flashOn = (state, ms) => {
    clearTimeout(back);
    a.show(state);
    back = setTimeout(() => a.show(rest()), ms);
  };

  pinBtn.addEventListener('click', () => {
    pinned = !pinned;
    clearTimeout(back);
    a.show(rest());
    b.show(rest());
    pinBtn.setAttribute('aria-pressed', pinned ? 'true' : 'false');
    pinLabel.textContent = pinned ? 'Unpin' : 'Pin expanded pill';
    status.textContent = pinned
      ? 'Pinned: the clock, the next event and the weather, on both screens.'
      : 'Resting as the clock again, with what is playing.';
  });
  wsBtn.addEventListener('click', () => {
    workspace = (workspace + 1) % 4;
    const flash = a.views.flash;
    flash.strip.setActive(workspace);
    flashOn('flash', 1200);
    status.textContent = `Workspace ${workspace + 1}: the strip flashes for 1.2 s on the screen you are using.`;
  });
  const switchLayout = () => {
    layout = (layout + 1) % LAYOUTS.length;
    layoutView.setLayout(...LAYOUTS[layout]);
    flashOn('layout', 1600);
    status.textContent = `Layout ${LAYOUTS[layout][0]}, ${LAYOUTS[layout][1]}, on the screen you are using.`;
  };
  layoutBtn.addEventListener('click', switchLayout);
  onceVisible(stage, () => !reduced() && setTimeout(() => wsBtn.click(), 900));
  setInterval(() => $$('.i-c-clock', stage).forEach((c) => (c.textContent = now())), 15000);
})();
