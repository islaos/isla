// The launcher stage: search the demo apps, Enter opens or switches to one.
(function () {
  'use strict';

  const { $, now, appList, stageIsland, onceVisible } = window.IslaSite;
  const { island, stage, fit } = stageIsland('isla-launcher', 580);
  const status = $('#launcher-status');
  const reopen = $('#launcher-reopen');
  const apps = appList();
  // The pill rests as the clock; a switch flashes the workspace strip for 1.2 s.
  let workspace = 0;
  let back = 0;
  island.define('compact', { minimal: true, time: now() });
  const flash = island.define('flash', {
    view: 'glance_home_flash',
    time: now(),
    workspaces: [1, 2, 3, 4].map((n) => ({ label: n })),
    active: 0,
  });
  const flashTo = (ws) => {
    workspace = ws;
    flash.strip.setActive(ws);
    island.show('flash');
    clearTimeout(back);
    back = setTimeout(() => island.current === 'flash' && island.show('compact'), 1200);
  };
  const launcher = island.define('launcher', {
    apps,
    interactive: true,
    label: 'Search apps in the demo launcher',
    onPick: (app) => {
      if (app.open) {
        flashTo(app.ws);
        status.textContent = `Switched to ${app.name} on workspace ${app.ws + 1}. No second window.`;
      } else {
        island.show('compact');
        app.open = true;
        app.ws = workspace;
        status.textContent = `Opened ${app.name} on workspace ${workspace + 1}. Search it again and Enter switches to it.`;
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
