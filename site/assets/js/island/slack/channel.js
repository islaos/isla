// The open channel in Isla's design: its header and tabs, the messages and the composer with a misspelled word.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;
  const { PEOPLE, avatar } = window.IslaParts.slack;

  // #design, invented: yesterday, a day divider, today with a thread, a
  // "New" line, a mention and the huddle ask.
  const MESSAGES = [
    { who: 'theo', time: '17:42', text: 'The icon set for the settings screens is in the shared library. Every glyph sits on the 24 px grid now.' },
    { who: 'lia', time: '17:50', text: 'Lovely. I left notes on the empty states in the onboarding canvas.', reactions: [['heart', 4, true], ['check', 2]] },
    { day: 'Today' },
    {
      who: 'noor',
      time: '09:12',
      text: 'Morning! Summary of the interviews: 5 of 6 people found the new onboarding clearer. The invite step is still where they stall.',
      thread: { count: 4, last: 'Last reply 12 min ago', who: ['priya', 'jonas', 'lia'] },
    },
    { fresh: true },
    { who: 'priya', time: '10:03', text: 'I pushed the revised invite screen. The single field is now a list with suggestions from the directory.', reactions: [['heart', 3], ['eye', 2, true]] },
    { who: 'jonas', time: '10:07', mention: true, text: 'can we fit the directory suggestions into 2.4? On my side it is two days of work.' },
    { who: 'priya', time: '10:15', text: 'Huddle in five? I want to walk through the new onboarding with everyone.' },
  ];

  // The channel header: name, topic, the member stack, Huddle and more.
  function header() {
    const stack = h('span', 'sk-stack', [avatar('priya', 20), avatar('jonas', 20), avatar('noor', 20), h('b', null, '14')]);
    const huddle = h('span', 'sk-chip', [glyph('headphones'), 'Huddle']);
    const title = h('div', 'sk-ch-title', [h('b', null, [glyph('pound'), 'design', glyph('chevron_down')]), h('span', null, 'Interface, onboarding and the design system')]);
    const tabs = h('div', 'sk-tabs', [
      h('span', 'sk-tab is-on', [glyph('message'), 'Messages']),
      h('span', 'sk-tab', [glyph('document'), 'Canvas']),
      h('span', 'sk-tab', [glyph('f_other'), 'Files']),
      h('span', 'sk-tab sk-tab-add', glyph('plus')),
    ]);
    return h('header', 'sk-ch-head', [h('div', 'sk-ch-row', [title, stack, huddle, glyph('dots', 'sk-ch-more')]), tabs]);
  }

  function reactions(list) {
    const chips = list.map(([g, n, mine]) => h('span', 'sk-react' + (mine ? ' is-mine' : ''), [glyph(g), String(n)]));
    return h('div', 'sk-reacts', chips);
  }

  function thread(t) {
    return h('div', 'sk-thread', [h('span', 'sk-thread-av', t.who.map((k) => avatar(k, 20))), h('b', null, t.count + ' replies'), h('span', null, t.last)]);
  }

  function message(m) {
    if (m.day) return h('div', 'sk-day', h('span', null, [m.day, glyph('chevron_down')]));
    if (m.fresh) return h('div', 'sk-new', h('span', null, 'New'));
    const body = h('p', 'sk-text', m.mention ? [h('span', 'sk-mention', '@' + PEOPLE.you.name), ' ' + m.text] : m.text);
    return h('article', 'sk-msg' + (m.mention ? ' is-mention' : ''), [
      avatar(m.who, 36),
      h('div', 'sk-msg-main', [
        h('div', 'sk-msg-head', [h('b', null, PEOPLE[m.who].name), h('time', null, m.time)]),
        body,
        m.reactions ? reactions(m.reactions) : null,
        m.thread ? thread(m.thread) : null,
      ]),
    ]);
  }

  // The composer: a draft with one misspelled word underlined by the
  // spell check (pt-BR and en-US at once in the shell), its toolbar and
  // the send button. `fix(word)` replaces the word, as the menu's
  // suggestion does.
  function composer() {
    const miss = h('span', 'sk-miss', 'invte');
    const draft = h('div', 'sk-draft', ['Looks great. One more pass on the ', miss, ' screen and it ships.']);
    draft.tabIndex = 0;
    draft.setAttribute('role', 'textbox');
    draft.setAttribute('aria-label', 'Message #design. Press the menu key or Shift+F10 for spelling suggestions.');
    const tools = h('div', 'sk-tools', [
      ...['plus', 'format_text', 'emoticon', 'at'].map((g) => glyph(g)),
      h('i', 'sk-tools-sep'),
      glyph('video'),
      glyph('microphone'),
      h('span', 'sk-send', [glyph('send'), h('i'), glyph('chevron_down')]),
    ]);
    const el = h('div', 'sk-composer', [draft, tools]);
    return {
      el,
      draft,
      miss,
      fix(word) {
        miss.replaceWith(document.createTextNode(word));
        this.miss = null;
      },
    };
  }

  function channel() {
    const list = h('div', 'sk-msgs', MESSAGES.map(message));
    const compose = composer();
    return { el: h('section', 'sk-channel', [header(), list, compose.el]), list, compose };
  }

  // `message(m)` also draws a message the explorer adds (a sample, a reply).
  Object.assign(window.IslaParts.slack, { channel, message });
})();
