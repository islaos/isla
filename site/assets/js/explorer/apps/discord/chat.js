// Discord's open channel or direct message: the header, the messages, the composer and the member list card.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;
  const { button, avatar, field } = window.IslaParts.webPage;
  const dc = window.IslaParts.dc;

  // What is open: a server channel or a direct message.
  function current() {
    const { state } = dc;
    const s = state.server;
    const c = state.open[s];
    if (s === 'home') {
      const d = dc.dm(c);
      return { home: true, key: dc.key(s, c), dm: d, name: dc.dmName(d), label: '@' + dc.dmName(d) };
    }
    const server = dc.server(s);
    return { home: false, key: dc.key(s, c), server, name: c, topic: server.topics[c], label: '#' + c };
  }

  function header(ctx, cur) {
    const title = cur.home
      ? [dc.dmFace(cur.dm, 24), h('b', null, cur.name)]
      : [glyph('pound', 'dc-head-hash'), h('b', null, cur.name), h('i', 'dc-head-sep'), h('span', 'dc-topic', cur.topic)];
    const members = button('dc-icon' + (dc.state.members ? ' is-on' : ''), glyph('account_multiple'), 'Member list', () => ctx.api.toggleMembers());
    members.setAttribute('aria-pressed', dc.state.members ? 'true' : 'false');
    const tools = cur.home ? [glyph('phone'), glyph('video'), glyph('pin')] : [glyph('forum'), glyph('bell'), glyph('pin')];
    const search = h('span', 'dc-search', ['Search', glyph('magnify')]);
    return h('header', 'dc-head', [h('div', 'dc-head-title', title), h('div', 'dc-head-tools', [...tools, cur.home && cur.dm.name === undefined ? null : members, search])]);
  }

  // Discord's start of a conversation, above its first message.
  function welcome(cur) {
    if (cur.home && cur.dm.name) return h('div', 'dc-welcome', [h('b', null, cur.name), h('span', null, 'Welcome to the beginning of the ' + cur.name + ' group.')]);
    if (cur.home) return h('div', 'dc-welcome', [h('b', null, cur.name), h('span', null, 'This is the beginning of your direct message history with ' + cur.name + '.')]);
    return h('div', 'dc-welcome', [h('span', 'dc-welcome-hash', glyph('pound')), h('b', null, 'Welcome to #' + cur.name), h('span', null, 'This is the start of the #' + cur.name + ' channel.')]);
  }

  const day = (time) => time.replace(/ at .*$/, '');
  const hour = (time) => (/(\d\d:\d\d)$/.exec(time) || [, ''])[1];

  function body(m) {
    return h('p', 'dc-text', m.mention ? [h('span', 'dc-at', '@Sam Rivera'), ' ' + m.text] : m.text);
  }

  // One message: a full one (avatar, name, time) when its author or its
  // day changes, else only its text. A fresh one arrives once.
  function message(m, prev) {
    const p = dc.PEOPLE[m.who];
    const cls = 'dc-msg' + (m.mention ? ' is-mention' : '') + (m.fresh ? ' is-fresh' : '');
    m.fresh = false;
    if (prev && prev.who === m.who && day(prev.time) === day(m.time)) {
      return h('article', cls + ' is-follow', [h('time', 'dc-hover-time', hour(m.time)), body(m)]);
    }
    const name = h('b', 'dc-name', p.name);
    if (p.role) name.style.setProperty('--role', p.role);
    return h('article', cls, [avatar(p, 40), h('div', 'dc-msg-main', [h('div', 'dc-msg-head', [name, h('time', null, m.time)]), body(m)])]);
  }

  function messages(cur) {
    const list = dc.thread(cur.key);
    return [welcome(cur), ...list.map((m, i) => message(m, list[i - 1]))];
  }

  // The member list card: online first, by status, then offline.
  function members(cur) {
    const ids = cur.home ? cur.dm.who.concat('sam') : cur.server.members;
    const online = ids.filter((k) => dc.PEOPLE[k].status !== 'offline');
    const offline = ids.filter((k) => dc.PEOPLE[k].status === 'offline');
    const row = (k) => {
      const p = dc.PEOPLE[k];
      const name = h('span', 'dc-member-name', p.name);
      if (p.role && p.status !== 'offline') name.style.setProperty('--role', p.role);
      return h('div', 'dc-member' + (p.status === 'offline' ? ' is-offline' : ''), [avatar(p, 32, 'is-' + p.status), name]);
    };
    const group = (label, list) => (list.length ? [h('div', 'dc-member-cat', label + ', ' + list.length), ...list.map(row)] : []);
    return h('aside', 'dc-members', [...group('Online', online), ...group('Offline', offline)]);
  }

  // The composer: Enter posts the visitor's message in the open channel.
  function composer(ctx) {
    const input = field('dc-input', 'Message', (text) => ctx.api.send(text));
    const el = h('div', 'dc-composer', [h('span', 'dc-icon dc-attach', glyph('plus')), input, h('span', 'dc-gif', 'GIF'), h('span', 'dc-icon', glyph('emoticon'))]);
    return { el, input };
  }

  Object.assign(dc, { current, header, messages, members, composer });
})();
