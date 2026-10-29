// Explorer previews: Calendar, Join the meeting, Slack and Settings.
(function () {
  'use strict';

  const X = window.IslaExplorer;
  const { h } = window.Isla;
  const { SAMPLE } = window.IslaSite;

  const step = (line, fn, hold) => (ctx) => {
    ctx.say(line);
    fn(ctx);
    return hold;
  };
  const show = (name, data, w, hgt) => (ctx) => {
    ctx.island.define(name, Object.assign({}, SAMPLE, data));
    ctx.island.show(name);
    ctx.island.setScale(Math.min(1, (ctx.W - 24) / (w || 1), (ctx.H - 24) / (hgt || 1)));
    ctx.onEnd(() => ctx.island.setScale(1));
  };

  X.script('calendar', [
    step('The **Calendar** glance: the next event, and how soon.', show('x-calendar-row', { view: 'glance_calendar' })),
    step('Click it: today and tomorrow, **Join** on meetings.', show('x-calendar-card', { view: 'card_calendar' }), 2600),
    step('**Super+Shift+C** opens the app: agenda, week, month.', (ctx) => ctx.island.views['x-calendar-card'].el.querySelector('.g-foot').classList.add('x-hit'), 2400),
  ]);

  X.script('meeting', [
    step('Ten minutes before, the pill counts down.', show('x-meeting-arrive', { view: 'glance_meeting', phase: 'arrive' }), 2000),
    step('Two minutes before, the waiting room opens.', show('x-meeting-room', { view: 'card_meeting' }), 2600),
    step('**Super+Alt+J** joins it: Meet opens in the browser.', show('x-meeting-call', { view: 'glance_meeting', phase: 'call', elapsed: 4000 }), 3000),
  ]);

  const m = SAMPLE.messages[1];
  X.script('slack', [
    step('A Slack message. **Super+A** opens Slack.', show('x-slack-note', { view: 'notification', notification: { summary: m.from, body: m.text, app: 'slack', when: 'now' } }), 2000),
    step('Your workspaces in the island; **Super+A** again tucks it away.', show('x-slack-app', { view: 'slack' }, 1180, 780), 3000),
    step("A huddle's screen share asks with Isla's own picker.", show('x-slack-share', { view: 'share_picker' }, 760, 560), 2600),
  ]);

  function keep(ctx, n) {
    const s = ctx.s;
    s.sub.textContent = n ? 'They go back on their own unless you keep them' : "Hyprland's own rules come back when it reloads";
    s.count.textContent = n ? n + ' s' : '';
    s.keep.className = 'i-mbtn is-sm ' + (n ? 'is-accent' : 'x-off');
    for (const c of s.scale.children) c.className = c.textContent === (ctx.n ? '125%' : '100%') ? 'is-on' : '';
  }
  X.script('settings', [
    step('**Super+Shift+,** opens Settings, every setting in one app.', (ctx) => {
      const s = (ctx.s = { scale: h('span', 'x-seg', ['100%', '125%', '150%'].map((o) => h('span', null, o))), sub: h('small'), count: h('span'), keep: h('span', null, 'Keep') });
      const row = (title, ...more) => h('div', 'x-row', [h('span', null, [h('b', null, title), more[0]]), ...more.slice(1)]);
      const page = h('div', 'x-main', [h('h3', null, 'Displays'), row('Scale', null, s.scale), row('Changes apply for this session', s.sub, s.count, s.keep)]);
      ctx.layer('is-passive', true).append(h('div', 'x-app', page));
      keep(ctx, 0);
    }, 2000),
    step('A new scale applies at once and counts down; without **Keep**, it goes back.', (ctx) => {
      ctx.n = 15;
      keep(ctx, ctx.n);
      ctx.t = ctx.every(() => keep(ctx, --ctx.n), 1000);
    }, 3000),
    step('**Keep** holds it for this session.', (ctx) => {
      ctx.cancel(ctx.t);
      keep(ctx, 0);
    }, 2000),
  ]);
})();
