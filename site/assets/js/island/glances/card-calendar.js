// The Calendar card: the day tile, Today with the now line and Join, Tomorrow, and the foot row to the calendar.
(function () {
  'use strict';

  const { Views, h, glyph, rv } = window.Isla;
  const P = window.IslaParts.glance;

  const toneOf = (accounts, id) => ((accounts || []).find((a) => a.id === id) || {}).tone || 'var(--accent)';

  function dayHead(d, today) {
    const date = new Date();
    const ahead = today.filter((e) => !e.done);
    const last = ahead.length ? ahead[ahead.length - 1].end : null;
    const sub = ahead.length + ' ahead' + (last ? ', free after ' + last : '');
    return rv(
      h('div', 'g-head g-cal-head', [
        h('span', 'g-cal-tile', [
          h('small', null, date.toLocaleDateString('en-US', { weekday: 'short' })),
          h('b', null, String(date.getDate())),
        ]),
        h('div', 'g-head-text', [
          h('b', null, date.toLocaleDateString('en-US', { weekday: 'long', month: 'long', day: 'numeric' })),
          h('span', null, sub),
        ]),
        P.button('g-close', glyph('chevron_up'), 'Close', d && d.onClose),
      ]),
      60,
      '0.97'
    );
  }

  // The right side of a row: Join on the next Meet event, else its place
  // or a camera glyph for a call.
  function tail(d, e, isNext) {
    if (isNext && e.meet) {
      const join = P.button('g-join', [glyph('video'), 'Join'], 'Join ' + e.title, () => d && d.onJoin && d.onJoin(e));
      return h('span', 'g-cal-tail', [h('span', 'i-accent g-cal-lead', (d && d.lead) || 'in 18 min'), join]);
    }
    if (e.place) return h('span', 'g-cal-tail i-dim', [glyph('map_marker'), e.place]);
    if (e.meet) return h('span', 'g-cal-tail i-faint', glyph('video_outline'));
    return null;
  }

  function eventRow(d, e, accounts, isNext) {
    const bar = h('i', 'g-cal-bar');
    bar.style.setProperty('--tone', toneOf(accounts, e.account));
    const account = (accounts || []).find((a) => a.id === e.account);
    const r = h('div', 'g-cal-row', [h('b', 'g-tnum', e.time), bar, h('b', 'g-clip', e.title), tail(d, e, isNext)]);
    r.title = account ? account.label + ' calendar' : '';
    return r;
  }

  function todayList(d, today, accounts) {
    const done = today.filter((e) => e.done);
    const ahead = today.filter((e) => !e.done);
    const nextMeet = ahead.find((e) => e.meet);
    const now = h('div', 'g-cal-now', [h('span', 'i-faint', done.length ? done.length + ' done' : 'Now'), h('i')]);
    return [
      h('div', 'g-cal-sec', [h('b', null, 'Today'), h('span', 'i-faint', today.length + ' events')]),
      now,
      ...ahead.map((e) => eventRow(d, e, accounts, e === nextMeet)),
    ];
  }

  function tomorrowList(d, tomorrow, accounts) {
    const day = new Date(Date.now() + 86400000).toLocaleDateString('en-US', { weekday: 'long' });
    return [
      h('div', 'g-cal-sec', [h('b', null, 'Tomorrow'), h('span', 'i-faint', day)]),
      ...tomorrow.map((e) => eventRow(d, e, accounts, false)),
    ];
  }

  // calendar-final SPEC 5: 420 wide, radius 34, sections staggered 40 ms.
  Views.card_calendar = (d) => {
    const agenda = P.pick(d, 'agenda') || { today: [], tomorrow: [] };
    const accounts = P.pick(d, 'accounts');
    const foot = P.button(
      'g-foot',
      [glyph('calendar_month', 'i-dim'), h('span', 'g-foot-label', 'Open the calendar'), h('span', 'g-hint', 'Super+Shift+C'), glyph('chevron_right', 'i-faint')],
      null,
      () => d && d.onOpenApp && d.onOpenApp()
    );
    const el = h('div', 'i-view-inner g-card', [
      dayHead(d, agenda.today),
      P.box('g-cal', [...todayList(d, agenda.today, accounts), ...tomorrowList(d, agenda.tomorrow, accounts)], 100),
      rv(foot, 140, '0.97'),
    ]);
    return { el, w: 420, radius: 34 };
  };
})();
