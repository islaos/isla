// Discord's server rail and its channel card: channels, voice channels with who is in them, direct messages and the user panel.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;
  const { button, avatar } = window.IslaParts.webPage;
  const dc = window.IslaParts.dc;

  // Discord's mark, drawn in the island's ink on the Home button.
  const MARK =
    '<svg viewBox="0 0 24 24" width="22" height="22" fill="currentColor" aria-hidden="true"><path d="M20.32 4.37a19.8 19.8 0 0 0-4.89-1.52l-.08.04c-.21.38-.44.87-.61 1.25a18.27 18.27 0 0 0-5.49 0 12.6 12.6 0 0 0-.62-1.25l-.08-.04a19.74 19.74 0 0 0-4.88 1.52l-.04.03C.53 9.05-.32 13.58.1 18.06l.03.05a19.9 19.9 0 0 0 6 3.03l.08-.03c.46-.63.87-1.3 1.23-1.99l-.04-.1a13.1 13.1 0 0 1-1.88-.9l-.01-.12.38-.3h.07c3.93 1.8 8.18 1.8 12.07 0h.08l.37.3v.12c-.6.36-1.22.65-1.87.9l-.04.1c.36.7.77 1.36 1.22 2l.09.02a19.84 19.84 0 0 0 6-3.03l.03-.05c.5-5.18-.84-9.67-3.55-13.66l-.03-.03ZM8.02 15.33c-1.18 0-2.16-1.08-2.16-2.42 0-1.33.96-2.42 2.16-2.42 1.21 0 2.18 1.1 2.16 2.42 0 1.34-.96 2.42-2.16 2.42Zm7.97 0c-1.18 0-2.15-1.08-2.15-2.42 0-1.33.95-2.42 2.15-2.42 1.21 0 2.18 1.1 2.16 2.42 0 1.34-.95 2.42-2.16 2.42Z"/></svg>';

  const serverInitials = (name) =>
    name
      .split(/\s+/)
      .map((w) => w.charAt(0))
      .join('');

  // One rail entry: its pill on the left edge (unread, hover, open) and a
  // mention badge.
  function railItem(ctx, id, face, label) {
    const { state } = dc;
    const c = dc.count(id);
    const on = state.server === id;
    const b = button('dc-guild' + (on ? ' is-on' : '') + (c.n && !on ? ' is-unread' : ''), [h('i', 'dc-pill'), face], label, () => ctx.api.openServer(id));
    if (on) b.setAttribute('aria-current', 'true');
    if (c.at) b.append(h('span', 'dc-mentions', String(c.at)));
    b.title = label;
    return b;
  }

  function rail(ctx) {
    const home = h('span', 'dc-guild-face dc-home');
    home.innerHTML = MARK;
    const items = [railItem(ctx, 'home', home, 'Direct messages'), h('i', 'dc-rail-sep')];
    for (const s of dc.SERVERS) {
      const face = h('span', 'dc-guild-face', serverInitials(s.name));
      face.style.setProperty('--tone', s.tone);
      items.push(railItem(ctx, s.id, face, s.name));
    }
    items.push(h('span', 'dc-guild-face dc-add', glyph('plus')));
    return h('nav', 'dc-rail', items);
  }

  function channelRow(ctx, s, name) {
    const { state } = dc;
    const u = state.unread[dc.key(s.id, name)];
    const on = state.open[s.id] === name;
    const b = button('dc-ch' + (on ? ' is-on' : '') + (u ? ' is-unread' : ''), [glyph('pound'), h('span', 'dc-ch-name', name)], '#' + name, () => ctx.api.openChannel(s.id, name));
    if (u && u.at) b.append(h('span', 'dc-mentions', String(u.at)));
    if (on) b.setAttribute('aria-current', 'true');
    return b;
  }

  function voiceRows(ctx, s, v) {
    const { state } = dc;
    const here = state.voice && state.voice.server === s.id && state.voice.channel === v.id;
    const who = here ? v.in.concat('sam') : v.in;
    const row = button('dc-ch dc-voice' + (here ? ' is-here' : ''), [glyph('volume_high'), h('span', 'dc-ch-name', v.name)], 'Join ' + v.name, () => ctx.api.joinVoice(s.id, v.id));
    const people = who.map((k) => h('span', 'dc-voice-who' + (k === 'sam' && state.muted ? ' is-muted' : ''), [avatar(dc.PEOPLE[k], 22), dc.PEOPLE[k].name, k === 'sam' && state.muted ? glyph('microphone_off') : null]));
    return [row, ...people];
  }

  function category(label) {
    return h('div', 'dc-cat', [glyph('chevron_down'), label]);
  }

  function serverList(ctx, s) {
    return [
      h('div', 'dc-side-head', [h('b', null, s.name), glyph('chevron_down')]),
      h('div', 'dc-side-list', [
        category('Text channels'),
        ...s.text.map((c) => channelRow(ctx, s, c)),
        category('Voice channels'),
        ...s.voice.flatMap((v) => voiceRows(ctx, s, v)),
      ]),
    ];
  }

  // A direct message's picture: the person with their status, or a group's
  // people glyph.
  function dmFace(c, size, status) {
    if (!c.name) {
      const p = dc.PEOPLE[c.who[0]];
      return avatar(p, size, status ? 'is-' + p.status : null);
    }
    const a = h('span', 'xa-av dc-group-av', glyph('account_multiple'));
    a.style.setProperty('--tone', '#5d6ad1');
    a.style.setProperty('--size', size + 'px');
    a.setAttribute('aria-hidden', 'true');
    return a;
  }

  function dmRow(ctx, c) {
    const { state } = dc;
    const on = state.server === 'home' && state.open.home === c.id;
    const u = state.unread[dc.key('home', c.id)];
    const face = dmFace(c, 32, true);
    const sub = c.name ? c.who.length + 1 + ' members' : null;
    const b = button('dc-dm' + (on ? ' is-on' : '') + (u ? ' is-unread' : ''), [face, h('span', 'dc-dm-text', [h('b', null, dc.dmName(c)), sub ? h('span', null, sub) : null])], dc.dmName(c), () => ctx.api.openChannel('home', c.id));
    if (u) b.append(h('span', 'dc-mentions', String(u.n)));
    if (on) b.setAttribute('aria-current', 'true');
    return b;
  }

  function homeList(ctx) {
    return [
      h('div', 'dc-side-head dc-find', h('span', null, 'Find or start a conversation')),
      h('div', 'dc-side-list', [
        h('span', 'dc-ch dc-top', [glyph('account_multiple'), h('span', 'dc-ch-name', 'Friends')]),
        h('div', 'dc-cat dc-cat-dm', ['Direct messages', glyph('plus')]),
        ...dc.DMS.map((c) => dmRow(ctx, c)),
      ]),
    ];
  }

  // The user panel: the voice connection while in a voice channel, then
  // you, with mute, deafen and settings.
  function panel(ctx) {
    const { state } = dc;
    const v = state.voice;
    const voice = v
      ? h('div', 'dc-vc', [
          h('span', 'dc-vc-text', [h('b', null, [glyph('volume_high'), 'Voice connected']), h('span', null, dc.server(v.server).voice.find((x) => x.id === v.channel).name + ' / ' + dc.server(v.server).name)]),
          button('dc-icon dc-hangup', glyph('phone_hangup'), 'Disconnect', () => ctx.api.leaveVoice()),
        ])
      : null;
    const toggle = (g, on, label, run) => {
      const b = button('dc-icon' + (on ? ' is-off' : ''), glyph(g), label, run);
      b.setAttribute('aria-pressed', on ? 'true' : 'false');
      return b;
    };
    const me = h('div', 'dc-me', [
      avatar(dc.PEOPLE.sam, 32, 'is-online'),
      h('span', 'dc-me-text', [h('b', null, 'Sam Rivera'), h('span', null, v ? 'In voice' : 'Online')]),
      toggle('microphone', state.muted, 'Mute', () => ctx.api.toggleMute()),
      toggle('headphones', state.deafened, 'Deafen', () => ctx.api.toggleDeafen()),
      h('span', 'dc-icon', glyph('cog')),
    ]);
    return h('div', 'dc-panel', [voice, me]);
  }

  // The channel card: the server's channels or, at Home, the direct messages.
  function sidebar(ctx) {
    const s = dc.state.server === 'home' ? null : dc.server(dc.state.server);
    return h('aside', 'dc-side', [...(s ? serverList(ctx, s) : homeList(ctx)), panel(ctx)]);
  }

  Object.assign(dc, { rail, sidebar, dmFace });
})();
