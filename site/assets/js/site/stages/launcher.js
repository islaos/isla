// The launcher stage: search the demo apps, Enter opens or switches to one.
(function () {
  'use strict';

  const { $, now, appList, stageIsland, onceVisible } = window.IslaSite;
  const { island, stage, fit } = stageIsland('isla-launcher', 580);
  const status = $('#launcher-status');
  const reopen = $('#launcher-reopen');
  const apps = appList();
  const compact = island.define('compact', { time: now() });
  const launcher = island.define('launcher', {
    apps,
    interactive: true,
    label: 'Search apps in the demo launcher',
    onPick: (app) => {
      island.show('compact');
      if (app.open) {
        compact.strip.setActive(app.ws);
        status.textContent = `Switched to ${app.name} on workspace ${app.ws + 1}. No second window.`;
      } else {
        const ws = Number($('.i-ws-cell.is-active', compact.el).textContent) - 1;
        app.open = true;
        app.ws = ws;
        status.textContent = `Opened ${app.name} on workspace ${ws + 1}. Search it again and Enter switches to it.`;
      }
      reopen.hidden = false;
      reopen.focus({ preventScroll: true });
    },
    onDismiss: () => {
      island.show('compact');
      status.textContent = 'Closed. The pill is back to rest.';
      reopen.hidden = false;
      reopen.focus({ preventScroll: true });
    },
  });
  const open = (focus) => {
    launcher.setQuery('');
    island.show('launcher');
    reopen.hidden = true;
    status.textContent = 'Type, use the arrow keys, press Enter.';
    if (focus) launcher.input.focus({ preventScroll: true });
  };
  island.show('compact');
  fit();
  reopen.addEventListener('click', () => open(true));
  island.body.addEventListener('click', () => island.current === 'compact' && open(true));
  onceVisible(stage, () => open(false));
})();
