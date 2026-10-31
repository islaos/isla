// Telegram's middle column: the chat header, the message bubbles on the sheet and the composer with its send button.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;
  const { button, avatar, field } = window.IslaParts.webPage;
  const tg = window.IslaParts.tg;

  function header(c) {
    const tools = [glyph('magnify'), c.kind === 'personal' ? glyph('phone') : null, glyph('dots')];
    return h('header', 'tg-head', [avatar(c, 40), h('span', 'tg-head-who', [h('b', null, c.name), h('span', c.status === 'online' ? 'is-online' : null, c.status)]), h('span', 'tg-head-tools', tools)]);
  }

  function meta(m) {
    return h('span', 'tg-meta', [m.channel ? [glyph('eye'), '1.2K '] : null, m.time, m.out ? glyph('check_all') : null].flat());
  }

  function text(m) {
    return h('span', 'tg-text', m.mention ? [h('span', 'tg-at-name', '@sam'), ' ' + m.text] : m.text);
  }

  // Whether two messages belong to one run (same sender, same side).
  const sameRun = (a, b) => !!a && !!b && a.who === b.who && !!a.out === !!b.out;

  // The name over a run's first bubble: the sender in a group, the channel
  // in a channel.
  function sender(c, m, group) {
    if (group) {
      const name = h('b', 'tg-from', tg.PEOPLE[m.who].name);
      name.style.setProperty('--tone', tg.PEOPLE[m.who].tone);
      return name;
    }
    return m.channel ? h('b', 'tg-from', c.name) : null;
  }

  const flags = (m, lastOfRun) => [m.out ? 'out' : 'in', lastOfRun && 'is-last', m.fresh && 'is-fresh', m.mention && 'is-mention'].filter(Boolean).join(' ');

  // One bubble; in a group, the sender's name opens a run of theirs and
  // their avatar closes it, as in Telegram.
  function bubble(c, m, prev, next) {
    const group = c.kind === 'group' && !m.out;
    const lastOfRun = !sameRun(m, next);
    const cls = 'tg-msg ' + flags(m, lastOfRun);
    m.fresh = false;
    const msg = h('div', cls, [sameRun(prev, m) ? null : sender(c, m, group), text(m), meta(m)]);
    if (!group) return msg;
    return h('div', 'tg-run', [lastOfRun ? avatar(tg.PEOPLE[m.who], 34) : h('span', 'tg-av-gap'), msg]);
  }

  function thread(c) {
    const list = c.thread;
    return [h('span', 'tg-day', 'Today'), ...list.map((m, i) => bubble(c, m, list[i - 1], list[i + 1]))];
  }

  // The composer: a rounded field (emoji, the message, attach) and the
  // round button, the microphone until there is text, then send.
  function composer(ctx) {
    const input = field('tg-input', 'Message', (t) => ctx.api.send(t));
    const send = button('tg-send', [glyph('microphone', 'tg-send-mic'), glyph('send', 'tg-send-go')], 'Record a voice message', () => {
      const t = input.value.trim();
      if (!t) return;
      input.value = '';
      input.dispatchEvent(new Event('input'));
      ctx.api.send(t);
      input.focus({ preventScroll: true });
    });
    input.addEventListener('input', () => {
      const has = input.value.trim() !== '';
      send.classList.toggle('has-text', has);
      send.setAttribute('aria-label', has ? 'Send message' : 'Record a voice message');
    });
    const el = h('div', 'tg-composer', [h('label', 'tg-field', [glyph('emoticon'), input, glyph('paperclip')]), send]);
    return { el, input };
  }

  Object.assign(tg, { header, thread, composer });
})();
