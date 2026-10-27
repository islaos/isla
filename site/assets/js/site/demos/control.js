// The Control center stage: Super+C grows the pill into the quick toggles; Dark mode and Night light change the stage.
(function () {
  'use strict';

  const { reduced } = window.Isla;
  const { $, now, stageIsland, onceVisible } = window.IslaSite;
  const { island, stage, fit } = stageIsland('isla-control', 420);
  const host = $('#isla-control');
  const toggle = $('#control-toggle');
  const label = $('#control-label');
  const status = $('#control-status');

  // What each tile does in the shell, said when it flips.
  const LINES = {
    wifi: ['Wi-Fi is on, joined to Casa Alta.', 'Wi-Fi is off. The arrow opens the Network page.'],
    bluetooth: ['Bluetooth is on, with earbuds and a keyboard.', 'Bluetooth is off.'],
    dnd: ['Do not disturb: messages wait in Pending, without a sound.', 'Notifications arrive as glances again.'],
    night: ['Night light warms the screen over two seconds, until sunrise.', 'Night light is off.'],
    power: ['Performance: full clocks for games and builds.', 'Balanced: the default for daily work.'],
    awake: ['Keep awake: no dimming or locking for an hour.', 'Keep awake is off.'],
    vpn: ['NordVPN is connected through Portugal.', 'The VPN is off.'],
    dark: ['Dark mode: the island on pure black.', 'Light: everything light, the pill included. GTK and apps follow.'],
    game: ['Game mode: Do not disturb, Performance, the minimal pill, no animations.', 'Game mode is off.'],
  };
  const say = (text) => (status.textContent = text);

  island.define('compact', { minimal: true, time: now() });
  island.define('control', {
    onToggle(id, on) {
      say(LINES[id][on ? 0 : 1]);
      if (id === 'dark') {
        host.classList.toggle('isla-theme-light', !on);
        stage.dataset.mode = on ? 'dark' : 'light';
      }
      if (id === 'night') stage.classList.toggle('is-night', on);
    },
    onSlide(kind, value) {
      say(kind === 'volume' ? `Volume ${value}% on Studio speakers.` : `Brightness ${value}% on both monitors, over DDC/CI.`);
    },
  });
  island.show('compact');
  fit();

  let open = false;
  function setOpen(on) {
    open = on;
    island.show(on ? 'control' : 'compact');
    toggle.setAttribute('aria-pressed', on ? 'true' : 'false');
    label.textContent = on ? 'Close the Control center' : 'Open the Control center';
  }
  toggle.addEventListener('click', () => setOpen(!open));
  document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape' && open && stage.contains(document.activeElement)) {
      setOpen(false);
      toggle.focus({ preventScroll: true });
    }
  });
  onceVisible(stage, () => setTimeout(() => setOpen(true), reduced() ? 0 : 400));
})();
