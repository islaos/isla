// The Slack page's frame in Isla's design: the top bar, Slack's tab rail and the sidebar card.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;

  // An invented workspace and its people; nobody here is real.
  const PEOPLE = {
    priya: { name: 'Priya Okafor', tone: '#c061cb' },
    jonas: { name: 'Jonas Lind', tone: '#62a0ea' },
    noor: { name: 'Noor Haddad', tone: '#e5a50a' },
    theo: { name: 'Theo Marsh', tone: '#3a9a7a' },
    lia: { name: 'Lia Costa', tone: '#e66a50' },
    you: { name: 'Sam Rivera', tone: '#8a7cf0' },
  };
  const CHANNELS = [
    { name: 'general' },
    { name: 'design', on: true },
    { name: 'product', unread: true },
    { name: 'support', unread: true, badge: 2 },
    { name: 'engineering' },
    { name: 'leadership', locked: true },
    { name: 'launches' },
    { name: 'random', muted: true },
  ];
  const DMS = [
    { who: 'priya', unread: true, badge: 1 },
    { who: 'jonas' },
    { who: 'noor', away: true },
    { who: 'theo' },
    { who: 'you', me: true },
  ];

  const initials = (name) =>
    name
      .split(/\s+/)
      .map((w) => w.charAt(0))
      .join('')
      .slice(0, 2);

  // A square avatar with initials on the person's tone (radius 10 at 36).
  function avatar(key, size, cls) {
    const p = PEOPLE[key];
    const node = h('span', 'sk-av' + (cls ? ' ' + cls : ''), size > 24 ? initials(p.name) : p.name.charAt(0));
    node.style.setProperty('--tone', p.tone);
    node.style.setProperty('--size', size + 'px');
    node.setAttribute('aria-hidden', 'true');
    return node;
  }

  // The top bar (40): history buttons, the search pill and your avatar.
  function topBar() {
    const nav = h('div', 'sk-top-nav', ['menu', 'back', 'forward', 'recent'].map((g) => glyph(g)));
    nav.children[2].classList.add('i-faint');
    return h('div', 'sk-top', [nav, h('div', 'sk-search', [glyph('magnify'), 'Search Driftwood']), h('span', 'sk-top-end', avatar('you', 28, 'is-me'))]);
  }

  // Slack's own tab rail (56): the workspace, Home, DMs, Activity, Files, Later, More.
  function rail() {
    const tab = (g, on, dot) => h('span', 'sk-rail-tab' + (on ? ' is-on' : '') + (dot ? ' has-dot' : ''), glyph(g));
    return h('div', 'sk-rail', [
      h('span', 'sk-ws', 'D'),
      tab('home', true),
      tab('forum'),
      tab('bell_outline', false, true),
      tab('f_other'),
      tab('bookmark_outline'),
      tab('dots'),
      h('span', 'sk-rail-gap'),
      h('span', 'sk-rail-tab sk-rail-plus', glyph('plus')),
    ]);
  }

  function row(icon, label, flags) {
    const f = flags || {};
    const cls = ['sk-row', f.on && 'is-on', f.unread && 'is-unread', f.muted && 'is-muted'].filter(Boolean).join(' ');
    return h('div', cls, [icon, h('span', 'sk-row-label', label), f.badge ? h('span', 'sk-badge', String(f.badge)) : null]);
  }

  function dmRow(dm) {
    const p = PEOPLE[dm.who];
    const pic = h('span', 'sk-row-pic' + (dm.away ? ' is-away' : ''), avatar(dm.who, 20));
    const label = dm.me ? [p.name, h('span', 'sk-you', 'you')] : p.name;
    return row(pic, label, dm);
  }

  // The sidebar card (280): workspace head, the conversation filter, the
  // top entries, Channels and Direct messages.
  function sidebar() {
    const head = h('div', 'sk-side-head', [h('b', null, ['Driftwood', glyph('chevron_down')]), glyph('cog'), glyph('square_edit')]);
    const find = h('div', 'sk-find', [glyph('filter'), 'Find a conversation']);
    const tops = [
      ['forum', 'Threads'],
      ['headphones', 'Huddles'],
      ['send', 'Drafts and sent'],
      ['account_multiple', 'Directories'],
    ].map(([g, label]) => row(glyph(g), label));
    const channels = CHANNELS.map((c) => row(glyph(c.locked ? 'lock' : 'pound'), c.name, c));
    const section = (label) => h('div', 'sk-section', [glyph('chevron_down'), label]);
    const list = h('div', 'sk-side-list', [...tops, section('Channels'), ...channels, section('Direct messages'), ...DMS.map(dmRow)]);
    return h('aside', 'sk-side', [head, find, list]);
  }

  window.IslaParts.slack = { PEOPLE, avatar, topBar, rail, sidebar };
})();
