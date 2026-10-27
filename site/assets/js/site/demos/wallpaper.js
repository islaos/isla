// The wallpaper stage: a shader moving behind the pill, paused by a maximized window, a game, reduced motion or leaving the screen.
(function () {
  'use strict';

  const { reduced } = window.Isla;
  const { $, $$, now, stageIsland } = window.IslaSite;
  const { island, stage, fit } = stageIsland('isla-wall', 300);
  const status = $('#wall-status');
  const picks = $$('.wall-picks button');
  const maxBtn = $('#wall-max');
  const gameBtn = $('#wall-game');

  island.define('compact', { minimal: true, time: now() });
  island.show('compact');
  fit();

  // WallpaperActivity's reasons, first one wins; the lines are its words.
  const REASONS = {
    game: 'Paused: a game is running. Plays again when it closes.',
    reduced: 'Paused: Reduced motion is on.',
    maximized: 'Paused: a maximized window. Plays again when it is restored.',
  };
  const state = { wall: 'aurora', game: false, maximized: false, seen: false };

  function reason() {
    if (state.game) return 'game';
    if (reduced()) return 'reduced';
    if (state.maximized) return 'maximized';
    return '';
  }
  function paint() {
    const still = state.wall === 'image';
    const why = still ? '' : reason();
    stage.dataset.wall = state.wall;
    stage.classList.toggle('is-max', state.maximized);
    // Off screen the page stops it too, as nobody sees it.
    stage.classList.toggle('is-paused', still || !!why || !state.seen);
    status.textContent = still ? 'A still wallpaper: one texture, nothing redrawn.' : why ? REASONS[why] : 'Playing, 30 fps on DP-2.';
    picks.forEach((b) => b.setAttribute('aria-checked', b.dataset.wall === state.wall ? 'true' : 'false'));
    maxBtn.setAttribute('aria-pressed', state.maximized ? 'true' : 'false');
    gameBtn.setAttribute('aria-pressed', state.game ? 'true' : 'false');
    gameBtn.textContent = state.game ? 'Quit the game' : 'Start a game';
  }

  picks.forEach((b) =>
    b.addEventListener('click', () => {
      state.wall = b.dataset.wall;
      paint();
    })
  );
  maxBtn.addEventListener('click', () => {
    state.maximized = !state.maximized;
    paint();
  });
  gameBtn.addEventListener('click', () => {
    state.game = !state.game;
    paint();
  });
  window.matchMedia('(prefers-reduced-motion: reduce)').addEventListener('change', paint);
  new IntersectionObserver(([entry]) => {
    state.seen = entry.isIntersecting;
    paint();
  }).observe(stage);
  paint();
})();
