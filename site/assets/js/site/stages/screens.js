// The screens stage: two monitors, a pill on each, minimal mode and layouts.
(function () {
  'use strict';

  const { Island, reduced } = window.Isla;
  const { $, $$, now, stages, islands, onceVisible } = window.IslaSite;
  const minimalBtn = $('#screens-minimal');
  const minimalLabel = $('#screens-minimal-label');
  const layoutBtn = $('#screens-layout');
  const status = $('#screens-status');
  const stage = $('.stage-screens');
  // Both monitors carry the pill at one scale, the largest at which the
  // full pill still fits the narrower screen with room to spare.
  const pills = [];
  const make = (id, workspaces) => {
    const host = document.getElementById(id);
    const screen = host.closest('.screen');
    const island = new Island(host, { scale: 1 });
    island.define('compact', { time: now(), music: true, workspaces: workspaces.map((n) => ({ label: n })) });
    island.define('minimal', { view: 'compact', minimal: true, time: now(), music: true });
    island.show('compact');
    pills.push({ island, screen });
    islands.push(island);
    return island;
  };
  const a = make('isla-screen-a', [1, 2, 3, 4]);
  const b = make('isla-screen-b', [5, 6]);
  const fitPills = () => {
    const s = Math.min(0.8, ...pills.map(({ island, screen }) => (screen.clientWidth - 24) / (island.views.compact.width + 18)));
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
  let minimal = false;
  let osd = 0;
  const layoutView = a.define('layout', { code: LAYOUTS[0][0], name: LAYOUTS[0][1] });
  const rest = () => (minimal ? 'minimal' : 'compact');
  minimalBtn.addEventListener('click', () => {
    minimal = !minimal;
    clearTimeout(osd);
    a.show(rest());
    b.show(rest());
    minimalBtn.setAttribute('aria-pressed', minimal ? 'true' : 'false');
    minimalLabel.textContent = minimal ? 'Full pill' : 'Minimal pill';
    status.textContent = minimal
      ? 'Minimal on both screens: the clock and what is playing.'
      : 'Full pill on both screens, each with its own workspaces.';
  });
  const switchLayout = () => {
    layout = (layout + 1) % LAYOUTS.length;
    layoutView.setLayout(...LAYOUTS[layout]);
    a.show('layout');
    status.textContent = `Layout ${LAYOUTS[layout][0]}, ${LAYOUTS[layout][1]}, on the screen you are using.`;
    clearTimeout(osd);
    osd = setTimeout(() => a.show(rest()), 1600);
  };
  layoutBtn.addEventListener('click', switchLayout);
  onceVisible(stage, () => !reduced() && setTimeout(switchLayout, 900));
  setInterval(() => $$('.i-c-clock', stage).forEach((c) => (c.textContent = now())), 15000);
})();
