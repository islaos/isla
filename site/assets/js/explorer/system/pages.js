// The Control center's network and sound pages on the desk: Sound, Network, Bluetooth and Display, each live, Back to the tiles.
(function () {
  'use strict';

  const X = window.IslaExplorer;
  const K = X.kit;
  const back = () => X.open('control');

  // A page redraws itself after every change: `draw(P, paint)` returns kids.
  K.page = (id, draw) => {
    X.view(id, (ctx) => {
      const P = {};
      const paint = () => K.show(ctx, 'x-page-' + id, draw(P, paint));
      paint();
      return {
        escape: () => {
          back();
          return true;
        },
      };
    });
  };
  K.back = back;

  const OUTPUTS = ['Studio speakers', 'Headphones', 'Monitor speakers'];
  function sound(P, paint) {
    const out = P.out || OUTPUTS[0];
    const pickOut = (o) => () => {
      P.out = o;
      X.say('Sound plays on ' + o + '.');
      paint();
    };
    return [
      K.head('volume_high', 'Sound', out, back),
      K.group(
        K.label('Output'),
        OUTPUTS.map((o) => K.row({ icon: o === 'Headphones' ? 'headphones' : 'speaker', title: o, cls: out === o ? 'on' : '', run: pickOut(o) })),
        K.slider('volume_high', 'Volume', X.state.volume, (v) => X.set('volume', v))
      ),
      K.group(K.label('Input'), K.row({ icon: 'microphone', title: 'USB microphone', sub: 'In use by nothing', cls: 'on' })),
      K.group(K.label('App volumes'), K.slider('spotify', 'Spotify', 70, null, 'Spotify'), K.slider('chrome', 'Chrome', 100, null, 'Chrome')),
    ];
  }

  const NETS = ['Casa Alta', 'Harbor Guest', 'Lumen Cafe'];
  function netRows(P, paint, on) {
    const join = (n) => {
      P.net = n;
      P.ask = null;
      X.set('wifi', true);
      X.say('Connected to ' + n + '.');
      paint();
    };
    const pick = (n) => () => {
      if (n !== 'Harbor Guest') return join(n);
      P.ask = n;
      paint();
    };
    const sub = (n) => (n === on ? 'Connected' : n === 'Harbor Guest' ? 'WPA3' : 'Saved');
    const rows = NETS.map((n) => K.row({ icon: 'wifi', title: n, sub: sub(n), cls: n === on ? 'on' : '', run: pick(n) }));
    const ask = P.ask && P.ask !== on ? P.ask : null;
    const field = ask && K.field('Password for ' + ask, (v) => (v ? join(ask) : X.say('Type any password: nothing leaves this page.')), true);
    return rows.concat(field || []);
  }
  function network(P, paint) {
    const on = P.net || 'Casa Alta';
    const wifi = X.state.wifi;
    const toggle = () => {
      X.set('wifi', !wifi);
      paint();
    };
    return [
      K.head('wifi', 'Network', 'Wired, 1 Gb/s', back),
      K.group(K.row({ icon: 'monitor', title: 'Wired', sub: 'Connected, 1 Gb/s, enp6s0', on: true })),
      K.group(K.row({ icon: 'wifi', title: 'Wi-Fi', sub: wifi ? 'Connected to ' + on : 'Off', on: wifi, run: toggle }), wifi && netRows(P, paint, on)),
    ];
  }

  function pairing(P, paint) {
    const set = (change, said) => () => {
      Object.assign(P, change);
      if (said) X.say(said);
      paint();
    };
    if (P.paired) return null;
    return [
      K.group(K.label('Other devices', 'Scanning'), K.row({ icon: 'speaker', title: 'Pebble speaker', end: 'Pair', run: set({ asking: true }) })),
      P.asking && K.group(K.p('Pair with Pebble speaker? It asks without a code. If you did not start this, decline.'), K.buttons([{ label: 'Decline', run: set({ asking: false }) }, { label: 'Accept', cls: 'pri', run: set({ paired: true }, 'Paired with Pebble speaker.') }])),
    ];
  }
  function bluetooth(P, paint) {
    const toggle = () => {
      X.set('bluetooth', !X.state.bluetooth);
      paint();
    };
    return [
      K.head('bluetooth', 'Bluetooth', P.paired ? '2 connected' : '1 connected', back),
      K.group(
        K.row({ icon: 'bluetooth', title: 'Bluetooth', sub: 'Visible as "islabox" while this page is open', on: X.state.bluetooth, run: toggle }),
        K.label('My devices'),
        K.row({ icon: 'headphones', title: 'Studio buds', sub: 'Connected', cls: 'on' }),
        P.paired && K.row({ icon: 'speaker', title: 'Pebble speaker', sub: 'Connected', cls: 'on' })
      ),
    ].concat(pairing(P, paint) || []);
  }

  function display(P, paint) {
    const warm = X.state.warm;
    const toggle = () => {
      X.set('warm', !warm);
      paint();
    };
    return [
      K.head('monitor', 'Display', warm ? 'Night light on' : '2 monitors', back),
      K.group(
        K.label('Brightness, per monitor over DDC/CI'),
        K.row({ icon: 'monitor', title: 'Main monitor', sub: 'DP-2, 2560x1440, 155 Hz' }),
        K.slider('brightness', 'Brightness of the main monitor', X.state.brightness, (v) => X.set('brightness', v)),
        K.row({ icon: 'monitor', title: 'Second monitor', sub: 'HDMI-A-1, 1920x1080, 60 Hz' }),
        K.slider('brightness', 'Brightness of the second monitor', 60)
      ),
      K.group(K.row({ icon: 'sun_thermometer', title: 'Night light', sub: warm ? 'On until 06:12' : 'Turns on at sunset, 18:42', on: warm, run: toggle }), K.slider('sun_thermometer', 'Night light warmth', 45, null, '3800 K')),
    ];
  }

  K.page('sound', sound);
  K.page('network', network);
  K.page('bluetooth', bluetooth);
  K.page('display', display);
})();
