// The music stage: the resting pill playing, the track peek and the Spotify panel.
(function () {
  'use strict';

  const { reduced } = window.Isla;
  const { $$, now, TRACKS, stageIsland, onceVisible } = window.IslaSite;
  const { island, stage, fit } = stageIsland('isla-music', 580);
  const buttons = $$('[data-music]');
  island.define('compact', { minimal: true, time: now(), music: false, track: TRACKS.happen });
  island.define('peek', { track: TRACKS.eventually });
  island.define('spotify', { track: TRACKS.eventually });
  let peekTimer = 0;
  const mark = (n) => buttons.forEach((b) => b.setAttribute('aria-pressed', b.dataset.music === n ? 'true' : 'false'));
  const go = (n) => {
    clearTimeout(peekTimer);
    mark(n);
    if (n === 'compact') {
      island.show('compact');
      island.music(true);
    } else if (n === 'peek') {
      island.show('peek');
      peekTimer = setTimeout(() => go('compact'), 2600);
    } else island.show('spotify');
  };
  island.show('compact');
  fit();
  mark('');
  buttons.forEach((b) => b.addEventListener('click', () => go(b.dataset.music)));
  island.body.addEventListener('click', () => island.current === 'compact' && go('spotify'));
  onceVisible(stage, () => {
    go('compact');
    if (!reduced()) peekTimer = setTimeout(() => go('peek'), 1800);
  });
})();
