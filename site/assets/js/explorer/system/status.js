// What the island reports on the desk: the System card (Super+M), a NixOS switch with its password prompt, the media keys' OSD, the Scratchpad and the Agents glance.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;
  const X = window.IslaExplorer;
  const K = X.kit;
  const F = window.IslaFeatures;

  // Invented numbers that wander a little every second while it shows.
  const wander = (v, d, lo, hi) => Math.max(lo, Math.min(hi, Math.round(v + (Math.random() - 0.5) * d)));
  function tile(icon, title, value, cap, bar) {
    const b = h('span', 'xs-bar');
    b.style.setProperty('--v', bar + '%');
    return h('div', 'xs-tile', [h('div', 'xs-th', [icon ? glyph(icon) : h('span'), title, h('b', null, value)]), b, h('span', 'xs-cap', cap)]);
  }
  X.view('system', (ctx) => {
    const s = { cpu: 18, gpu: 7, mem: 12.4, net: 3.2 };
    const draw = () =>
      K.show(ctx, 'x-system', [
        K.head('cpu', 'System', 'Up 3 days, 4 h, load ' + (s.cpu / 15).toFixed(1)),
        h('div', 'xs-tiles', [
          tile('cpu', 'CPU', s.cpu + '%', '54\u00b0 smoothed, 4.2 GHz', s.cpu),
          tile(0, 'GPU', s.gpu + '%', 'RTX 4070, 48\u00b0, 1.9 of 12 GB', s.gpu),
          tile(0, 'Memory', s.mem.toFixed(1) + ' GB', 'of 31 GB, swap 0', Math.round((s.mem / 31) * 100)),
          tile('drive', 'Disks', '44%', '/ 412 of 931 GB', 44),
        ]),
        K.buttons([{ label: 'Open btop', run: () => X.say('btop opens in a terminal, for every process.') }]),
      ]);
    draw();
    ctx.every(() => {
      Object.assign(s, { cpu: wander(s.cpu, 8, 4, 64), gpu: wander(s.gpu, 4, 1, 40), mem: Math.max(10, Math.min(16, s.mem + (Math.random() - 0.5) * 0.3)) });
      draw();
    }, 1000);
    ctx.say('CPU, GPU, memory and disks, every second while it shows. **Super+M** closes it.');
  });

  // NixOS switch: build, the password, activate, then a notification.
  function pillRow(ctx, text) {
    X.grow(ctx, 'x-nix-row', { view: 'ex_card', kids: [h('div', 'xs-osd', [glyph('nix'), h('b', null, 'Switching'), h('span', null, text)])], w: 'fit', pad: 28, h: 32, r: 16, cls: 'xs-pill' });
  }
  function build(ctx) {
    let n = 0;
    const t = ctx.every(() => {
      n = Math.min(63, n + 7);
      pillRow(ctx, `building ${n} of 63`);
      if (n < 63) return;
      ctx.cancel(t);
      pillRow(ctx, 'waiting for your password');
      X.polkit(ctx, { title: 'bash wants to run switch-to-configuration as the super user', details: [['Action', 'org.nixos.switch-to-configuration'], ['Identity', 'Alex Rivera (alex), you']] }, (ok) => {
        if (!ok) {
          X.rest();
          return X.say('Refused: the build stays, nothing switched.');
        }
        pillRow(ctx, 'activating');
        ctx.later(() => {
          X.rest();
          X.notify.post({ glyph: 'nix', n: { summary: 'NixOS switch done', body: 'Generation 412 is active.', icon: 'nix', actions: ['Show log'] }, onAction: () => true });
        }, 1500);
      });
    }, ctx.reduced() ? 300 : 500);
    X.say('The pill follows the build.');
  }
  X.view('nixos', (ctx) => {
    K.show(ctx, 'x-nix', [
      K.head('nix', 'NixOS', 'Generation 411, built 2 days ago'),
      K.group(K.p("Builds this computer's configuration and switches to it. It asks for your password before anything changes."), K.buttons([{ label: 'Switch', cls: 'pri', run: () => build(ctx) }])),
    ]);
    ctx.say('**Switch** builds and switches; the pill follows it and asks for your password first.');
  });

  // The media keys (OSD.qml): the volume bar on its own spring.
  X.view('media-keys', (ctx) => {
    const v = X.grow(ctx, 'x-vol', { view: 'volume', level: X.state.volume / 100 });
    const show = (level) => {
      X.set('volume', Math.round(level * 100));
      v.setLevel(level);
      ctx.cancel(ctx.osd);
      ctx.osd = ctx.later(() => X.rest(), 1600);
    };
    ctx.osd = ctx.later(() => X.rest(), 1600);
    X.osd = (dir) => show(Math.max(0, Math.min(1, X.state.volume / 100 + dir * 0.05)));
    ctx.onEnd(() => (X.osd = null));
    ctx.say('Volume, microphone, media and brightness keys each show their OSD. Here the **Up** and **Down** arrows stand in for the volume keys.');
    ctx.on(document, 'keydown', (e) => {
      const dir = { ArrowUp: 1, ArrowDown: -1, AudioVolumeUp: 1, AudioVolumeDown: -1 }[e.key];
      if (!dir) return;
      e.preventDefault();
      X.osd(dir);
    });
  });

  // The Scratchpad (Super+N): one plain text note, kept while the page is.
  let note = 'Buy ferry tickets for Saturday\nAsk Ines about the tiles';
  X.view('notes', (ctx) => {
    const area = h('textarea', 'ex-notes');
    area.value = note;
    area.setAttribute('aria-label', 'Scratchpad');
    area.addEventListener('input', () => (note = area.value));
    K.show(ctx, 'x-notes', [K.head('pencil', 'Scratchpad', 'Saved as you type'), area]);
    if (!ctx.phone) area.focus({ preventScroll: true });
    ctx.say('One plain text note, saved as you type. **Super+N** tucks it away.');
  });

  // The Agents glance: Paseo's agents; a waiting prompt answered on the pill.
  const robot = () => h('span', 'ig', F.glyphs.robot || '');
  X.view('agents', (ctx) => {
    const row = (kids) => X.grow(ctx, 'x-agents', { view: 'ex_card', kids: [h('div', 'xs-osd', kids)], w: 'fit', pad: 32, h: 32, r: 16, cls: 'xs-pill' });
    const ask = { summary: 'Claude Code wants to run a command', body: 'npm test -- upload', icon: 'console', actions: ['Deny', 'Always allow', 'Allow once'] };
    row([robot(), h('b', 'x-coral', '1 waiting'), h('span', null, '2 running')]);
    ctx.on(ctx.island.body, 'click', (e) => {
      if (ctx.island.current !== 'x-agents' || ctx.answered) return;
      e.stopPropagation();
      X.grow(ctx, 'x-agent-ask', { view: 'notification', notification: ask, interactive: true, onAction: (label) => {
        ctx.answered = true;
        row([glyph(label === 'Deny' ? 'close' : 'check_circle', label === 'Deny' ? '' : 'i-mok'), h('b', null, label === 'Deny' ? 'Denied' : 'Allowed'), h('span', null, '3 running')]);
        X.say(label === 'Deny' ? 'Denied: the agent stops and says why.' : 'The receipt; the agent goes on.');
      } });
      X.say('The prompt opens on the pill: answer it here, or in Paseo.');
    });
    ctx.say("The **Agents** glance: Paseo's agents, waiting ones first. Click it to answer the one that waits.");
  });
})();
