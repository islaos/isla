// The Isla Files stage: the Desk grown out of the pill, one button per part.
(function () {
  'use strict';

  const { $, $$, now, stageIsland, onceVisible } = window.IslaSite;
  // The Desk is wider than a phone at 0.4; let it shrink to fit.
  const { island, stage, fit } = stageIsland('isla-files', 1040, { min: 0.3 });
  const toggle = $('#files-toggle');
  const label = $('#files-label');
  const status = $('#files-status');
  const chapters = $$('[data-chapter]');
  let script = 0;
  island.define('compact', { minimal: true, time: now() });
  const files = island.define('files', {
    onStatus: (text) => (status.textContent = text),
    onDismiss: () => set(false, true),
  });
  island.show('compact');
  fit();
  const mark = (name) => chapters.forEach((b) => b.setAttribute('aria-pressed', b.dataset.chapter === name ? 'true' : 'false'));
  function set(on, focus) {
    clearTimeout(script);
    toggle.setAttribute('aria-pressed', on ? 'true' : 'false');
    label.textContent = on ? 'Close Files' : 'Open Files';
    if (on === (island.current === 'files')) {
      if (on && focus) files.focus();
      return;
    }
    island.show(on ? 'files' : 'compact');
    if (on) {
      mark('browse');
      status.textContent = 'Files, grown out of the pill. Right-click a file, or start typing to search.';
      if (focus) files.focus();
    } else {
      mark('');
      status.textContent = 'Closed. Super+E opens it again where you left off.';
      if (focus) toggle.focus({ preventScroll: true });
    }
  }
  const RUN = {
    browse: () => files.browse(),
    look: () => files.quickLook('walkthrough.mp4'),
    search: () => files.search('pets', true),
    shelf: () => files.shelf(),
    print: () => files.print('lease_2026.pdf'),
    scan: () => files.scan(),
  };
  chapters.forEach((b) =>
    b.addEventListener('click', () => {
      set(true, false);
      mark(b.dataset.chapter);
      RUN[b.dataset.chapter]();
    })
  );
  toggle.addEventListener('click', () => set(island.current !== 'files', true));
  island.body.addEventListener('pointerdown', () => clearTimeout(script));
  island.body.addEventListener('click', () => island.current === 'compact' && set(true, true));
  onceVisible(stage, () => (script = setTimeout(() => set(true, false), 500)));
})();
