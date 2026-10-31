// The Control center's other pages on the desk: Power (modes and the session), VPN, Tailscale and In use, each live, Back to the tiles.
(function () {
  'use strict';

  const X = window.IslaExplorer;
  const K = X.kit;

  const MODES = [
    ['saver', 'Power saver', 'sleep'],
    ['balanced', 'Balanced', 'balanced'],
    ['performance', 'Performance', 'speedometer'],
  ];
  const SESSION = [
    ['lock', 'Lock', 'lock'],
    ['suspend', 'Suspend', 'sleep'],
    ['logout', 'Log out', 'enter'],
    ['reboot', 'Restart', 'restart'],
    ['poweroff', 'Shut down', 'power'],
  ];
  const LINES = { saver: 'Lower clocks; moving wallpapers pause.', performance: 'Full clocks for games and builds.', balanced: 'The default for daily work.' };

  function power(P, paint) {
    const profile = X.state.profile;
    const pick = (id) => () => {
      if (X.state.game) X.say('Held at Performance by Game mode.');
      else X.set('profile', id);
      paint();
    };
    return [
      K.head('speedometer', 'Power', MODES.find((m) => m[0] === profile)[1], K.back),
      K.group(
        K.label('Power mode'),
        K.big(MODES.map(([id, label, icon]) => ({ icon, label, on: profile === id, run: pick(id) }))),
        K.p(X.state.game ? 'Held at Performance by Game mode.' : LINES[profile], 0, X.state.game && 'gamepad')
      ),
      K.group(K.label('Session'), K.big(SESSION.map(([id, label, icon]) => ({ icon, label, run: () => X.open(id) })))),
    ];
  }

  const COUNTRIES = ['Portugal', 'Spain', 'Netherlands', 'Japan'];
  function vpn(P, paint) {
    const on = X.state.vpn;
    const where = P.c || 'Portugal';
    const toggle = () => {
      X.set('vpn', !on);
      paint();
    };
    const pick = (c) => () => {
      P.c = c;
      X.set('vpn', true);
      X.say('Connected through ' + c + '.');
      paint();
    };
    return [
      K.head('vpn_on', 'VPN', on ? 'NordVPN, ' + where : 'Off', K.back),
      K.group(K.row({ icon: 'vpn_on', title: 'NordVPN', sub: on ? 'Connected' : 'Disconnected', on, run: toggle })),
      K.group(K.label('Countries'), COUNTRIES.map((c) => K.row({ icon: 'map_marker', title: c, cls: on && where === c ? 'on' : '', run: pick(c) }))),
    ];
  }

  const PEERS = [
    ['harbor-nas', '100.64.0.14'],
    ['pixel-8', '100.64.0.3'],
    ['studio-mac', 'offline'],
  ];
  function tailscale(P, paint) {
    const flip = (key) => () => {
      P[key] = key === 'exit' ? (P.exit ? null : 'harbor-nas') : !P[key];
      paint();
    };
    const end = (n) => (P.exit === n ? 'Exit node' : n === 'harbor-nas' ? 'Use as exit node' : '');
    return [
      K.head('vpn_on', 'Tailscale', 'tail1234.ts.net', K.back),
      K.group(K.row({ icon: 'vpn_on', title: 'Tailscale', sub: 'Connected as islabox', on: P.off !== true, run: flip('off') })),
      K.group(K.label('Peers'), PEERS.map(([n, ip]) => K.row({ icon: 'monitor', title: n, sub: ip, end: end(n), run: n === 'harbor-nas' ? flip('exit') : null }))),
    ];
  }

  function inuse(P, paint) {
    const mute = () => {
      P.muted = !P.muted;
      paint();
    };
    const rows = X.state.inuse
      ? [
          K.row({ icon: 'microphone', title: 'Chrome is using the microphone', sub: P.muted ? 'Muted for every app' : 'Since 13:52', end: P.muted ? 'Unmute' : 'Mute', run: mute }),
          K.row({ icon: 'video', title: 'Chrome is using the camera', sub: 'Since 13:52' }),
        ]
      : K.p('No app uses the microphone, a camera or the screen. Join the meeting (Simulate, then Join) and the dot comes.');
    return [K.head('microphone', 'In use', X.state.inuse ? 'Chrome, since 13:52' : 'Nothing right now', K.back), K.group(K.label('In use'), rows)];
  }

  K.page('power-mode', power);
  K.page('vpn', vpn);
  K.page('tailscale', tailscale);
  K.page('inuse', inuse);
})();
