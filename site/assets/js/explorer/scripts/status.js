// Tier B previews of what the island reports: the In use dot and group, the System card (Super+M) and a NixOS switch.
(function () {
  'use strict';

  const X = window.IslaExplorer;
  const { Views, h } = window.Isla;

  // A step: `data` (or what it returns) on the island as `name`.
  const S = (data, say, hold, name) => (ctx) => {
    ctx.island.define(name || 'x-sys', Object.assign({ view: 'ex_page' }, typeof data === 'function' ? data() : data));
    ctx.island.show(name || 'x-sys');
    if (say) ctx.say(say);
    return hold || 2000;
  };

  const use = (muted) => ({
    base: 'control',
    at: '.i-cc-head',
    k: [
      ['g', 'xs-use', ['l', 'In use'], ['r', 'microphone', 'Chrome is using the microphone', 'Since 13:52', muted ? 'Unmute' : 'Mute'], ['r', 'video', 'Chrome is using the camera', 'Since 13:52']],
      muted && ['t', 'Microphone muted for every app'],
    ],
  });
  X.script('inuse', [
    S({ base: 'compact', at: '.i-c-clock', minimal: true, k: [['d']] }, 'A dot after the clock: the microphone is in use.', 1800, 'x-dot'),
    S(use(), 'The Control center says who, since when.'),
    S(use(1)),
  ]);

  // Invented numbers; the GPU tile reads NVML.
  const sys = (cpu, gpu, load) => ({
    k: [
      ['h', 'cpu', 'System', 'Up 3 days, 4 h, load ' + load, 'Open btop'],
      [
        'k',
        [
          ['cpu', 'CPU', cpu + '%', '54\u00b0 smoothed, 4.2 GHz', cpu],
          [0, 'GPU', gpu + '%', 'RTX 4070, 48\u00b0, 1.9 of 12 GB', gpu],
          [0, 'Memory', '12.4 GB', 'of 31 GB, swap 0', 40],
          ['drive', 'Disks', '44%', '/ 412 of 931 GB', 44],
        ],
      ],
    ],
  });
  X.script('system', [S(sys(18, 7, '1.2'), 0, 1600), S(sys(31, 12, '1.4'), 'Every second while it shows.', 1400), S(sys(24, 9, '1.3'))]);

  const row = (s) => ({ k: [['o', 0, 'Switching', s]], w: 'fit', pad: 28, h: 32, r: 16, cls: 'xs-pill' });
  const card = (sub, k) => ({ k: [['h', 'nix', 'NixOS', sub], ['g'].concat(k)] });
  X.script('nixos', [
    S(card('No switch from here yet', [['p', "Builds this computer's configuration and switches to it. It asks for your password before anything changes."], ['b', ['Switch'], 'pri']]), 0, 1600),
    S(row('building 41 of 63'), 'The pill follows the build.', 1500, 'x-row'),
    (ctx) => {
      ctx.pk = ctx.layer('ex-dim is-shown', true);
      ctx.pk.append(h('div', 'xs-card', Views.ex_pk({ t: 'bash wants to run switch-to-configuration as the super user' }).el));
      return S(row('waiting for your password'), 'Activating asks first.', 1800, 'x-row')(ctx);
    },
    (ctx) => (ctx.pk.remove(), S(row('activating'), 0, 1300, 'x-row')(ctx)),
    S(() => card('Switched at ' + new Date().toTimeString().slice(0, 5), [['p', 'The new generation is active.', 'ok', 'check'], ['b', ['Show log']]]), 0, 1800),
  ]);
})();
