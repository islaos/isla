// Settings, Sound: the output and input with their pick lists, volumes and the input level, each app's volume and output, then the cards' profiles and the sample rate (control/sound/).
(function () {
  'use strict';

  const { h, appIcon } = window.Isla;
  const st = window.IslaParts.st;

  const OUTPUTS = [
    { id: 'studio', title: 'Studio speakers', sub: 'USB audio', glyph: 'speaker' },
    { id: 'q30', title: 'Soundcore Life Q30', sub: 'Bluetooth, A2DP', glyph: 'headphones' },
    { id: 'hdmi', title: 'LG UltraFine', sub: 'HDMI', glyph: 'monitor' },
  ];
  const INPUTS = [
    { id: 'yeti', title: 'Yeti Nano', sub: 'USB microphone', glyph: 'microphone' },
    { id: 'webcam', title: 'C920 webcam', sub: 'USB audio', glyph: 'video_outline' },
  ];
  const CARDS = [
    { id: 'usb', title: 'Studio speakers', profiles: ['Analog stereo output', 'Digital stereo (IEC958) output', 'Off'] },
    { id: 'hda', title: 'Built-in audio', profiles: ['Analog stereo duplex', 'Analog stereo output', 'Pro audio', 'Off'] },
  ];
  const RATES = [[0, 'Automatic'], [44100, '44.1 kHz'], [48000, '48 kHz'], [96000, '96 kHz']];

  const defaults = () => ({
    out: 'studio',
    inp: 'yeti',
    outLevel: 62,
    inLevel: 80,
    outMuted: false,
    inMuted: false,
    list: null,
    profiles: { usb: 'Analog stereo output', hda: 'Analog stereo duplex' },
    rate: 0,
    apps: [
      { name: 'Spotify', icon: 'spotify', level: 70, out: 'studio' },
      { name: 'Chrome', icon: 'chrome', level: 100, out: 'studio' },
      { name: 'Discord', icon: 'discord', level: 85, out: 'q30' },
    ],
  });

  // DeviceGroup.qml: the device row with its pick list, mute and volume.
  function device(c, p, input) {
    const all = input ? INPUTS : OUTPUTS;
    const kind = input ? 'inp' : 'out';
    const cur = all.find((x) => x.id === p[kind]);
    const muted = input ? 'inMuted' : 'outMuted';
    const level = input ? 'inLevel' : 'outLevel';
    const open = p.list === kind;
    const items = [st.caption(input ? 'Input' : 'Output'), st.row({ glyph: cur.glyph, title: cur.title, sub: cur.sub, trail: 'chevron_down', key: 'snd-' + kind, expanded: open, onClick: () => {
      p.list = open ? null : kind;
      c.redraw();
    } })];
    if (open) items.push(st.pick(all, cur.id, (it) => {
      p[kind] = it.id;
      p.list = null;
      if (!input) c.toast('Sound plays on ' + it.title);
      c.redraw();
    }, 'snd-pick'));
    const s = st.slider({ glyph: p[muted] ? (input ? 'microphone_off' : 'volume_off') : input ? 'microphone' : 'volume_high', label: input ? 'Input volume' : 'Output volume', value: p[level], key: 'snd-vol-' + kind,
      text: (v) => (p[muted] ? 'Muted' : v + '%'), buttonLabel: p[muted] ? 'Unmute' : 'Mute', onInput: (v) => (p[level] = v), onButton: () => {
        p[muted] = !p[muted];
        c.redraw();
      } });
    items.push(s.el);
    if (input) items.push(meter(p));
    return st.group(items);
  }

  // InputMeter.qml: the microphone's level in the success color.
  function meter(p) {
    const bar = h('span', 'st-meter' + (p.inMuted ? ' is-muted' : ''), h('i'));
    bar.setAttribute('aria-label', 'Input level');
    bar.setAttribute('role', 'img');
    return h('div', 'st-pad', bar);
  }

  // AppStream.qml and RouteChip.qml: an app's volume, and where it plays;
  // the chip moves it to the next output.
  function app(c, p, a) {
    const s = st.slider({ glyph: 'volume_high', label: a.name + ' volume', value: a.level, text: (v) => v + '%', onInput: (v) => (a.level = v) });
    s.lead.replaceChildren(appIcon(a.icon, 24));
    s.lead.after(h('b', 'st-app-name', a.name));
    const out = OUTPUTS.find((x) => x.id === a.out);
    const chip = st.button('st-route' + (a.out !== p.out ? ' is-moved' : ''), [st.g('speaker'), h('span', null, out.title), st.g('swap')], () => {
      const i = OUTPUTS.indexOf(out);
      a.out = OUTPUTS[(i + 1) % OUTPUTS.length].id;
      c.redraw();
    }, 'snd-route-' + a.name);
    chip.setAttribute('aria-label', 'Plays on ' + out.title + ', move to the next output');
    return h('div', 'st-app', [s.el, chip]);
  }

  // CardsGroup.qml: each card's profile from a pick list, and the rate.
  function cards(c, p) {
    const items = [st.caption('Card profiles')];
    for (const card of CARDS) {
      const open = p.list === card.id;
      items.push(st.row({ glyph: 'tune', title: card.title, sub: p.profiles[card.id], trail: 'chevron_down', key: 'snd-card-' + card.id, expanded: open, onClick: () => {
        p.list = open ? null : card.id;
        c.redraw();
      } }));
      if (open) items.push(st.pick(card.profiles.map((x) => ({ id: x, title: x })), p.profiles[card.id], (it) => {
        p.profiles[card.id] = it.id;
        p.list = null;
        c.redraw();
      }));
    }
    const sub = () => (p.rate ? 'For this session, until PipeWire restarts' : 'Automatic, running at 48 kHz');
    const rate = st.row({ title: 'Sample rate', sub: sub(), end: [st.seg('Sample rate', RATES, p.rate, (v) => {
      p.rate = v;
      rate.querySelector('.st-row-sub').textContent = sub();
    }, 'snd-rate')] });
    items.push(rate);
    return st.group(items);
  }

  window.IslaParts.stPages.sound = (c) => {
    const p = c.state('sound', defaults);
    const apps = st.group([st.caption('App volumes'), ...p.apps.map((a) => app(c, p, a))]);
    return st.page([device(c, p, false), device(c, p, true), apps, cards(c, p)]);
  };
})();
