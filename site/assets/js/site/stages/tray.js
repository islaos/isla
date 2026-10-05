// The tray stage: Slack's tray menu drawn by Isla, with a submenu.
(function () {
  'use strict';

  const { reduced } = window.Isla;
  const { $, now, today, stageIsland, onceVisible } = window.IslaSite;
  const { island, stage, fit } = stageIsland('isla-tray', 420);
  const status = $('#tray-status');
  const reopen = $('#tray-reopen');
  let script = 0;
  const notifications = {
    label: 'Notifications',
    children: [
      { label: 'All new messages', radio: true, on: true },
      { label: 'Direct messages and mentions', radio: true, on: false },
      { label: 'Nothing', radio: true, on: false },
      { sep: true },
      { label: 'Pause for one hour' },
    ],
  };
  const SLACK = [
    { label: 'Show Slack' },
    { sep: true },
    notifications,
    { label: 'Start at login', check: true },
    { label: 'Check for updates' },
    { sep: true },
    { label: 'Quit Slack' },
  ];
  const run = (entry) => {
    if (entry.radio) {
      notifications.children.forEach((c) => c.radio && (c.on = c === entry));
      status.textContent = `Notifications: ${entry.label}. Picking an entry closes the menu.`;
    } else if (entry.check !== undefined) {
      entry.check = !entry.check;
      status.textContent = `Start at login is ${entry.check ? 'on' : 'off'} now.`;
    } else status.textContent = `${entry.label}. Slack takes it from here.`;
  };
  const onMenu = (e) => {
    if (e.type === 'open') {
      status.textContent = 'Slack\u2019s menu, drawn by Isla. Notifications has a submenu.';
      reopen.hidden = true;
    } else if (e.type === 'drill') status.textContent = 'Drilled in. The back row or Esc returns.';
    else if (e.type === 'back') status.textContent = 'Back to the top level.';
    else if (e.type === 'run') run(e.entry);
    else if (e.type === 'close') {
      if (!/Notifications:|Start at login|Slack takes/.test(status.textContent)) status.textContent = 'Closed.';
      reopen.hidden = false;
    }
  };
  const view = island.define('expanded', { time: now(), date: today(), music: false, menus: { slack: SLACK }, onMenu });
  island.show('expanded');
  fit();
  island.settle();
  // A click on the panel but outside the menu puts the menu away.
  island.body.addEventListener('click', (e) => {
    clearTimeout(script);
    if (view.menuApp && !e.target.closest('.i-menu, .i-tray-app')) view.closeMenu();
  });
  island.body.addEventListener('keydown', () => clearTimeout(script));
  reopen.addEventListener('click', () => view.openMenu('slack', true));
  onceVisible(stage, () => {
    script = setTimeout(() => {
      view.openMenu('slack');
      if (!reduced()) script = setTimeout(() => view.menuApp && $('.i-m-row[aria-haspopup]', island.body).click(), 1800);
    }, 600);
  });
})();
