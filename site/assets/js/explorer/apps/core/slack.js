// Slack on the desk (Super+A): Isla's Slack view, the samples' messages added to #design, replies posted by you, and reveal scrolling to a message.
(function () {
  'use strict';

  const { Views } = window.Isla;
  const SP = window.IslaParts.slack;
  const added = [];
  const hm = () => new Date().toTimeString().slice(0, 5);

  // Views.slack plus the messages the desk added, newest last.
  Views.app_slack = (d) => {
    const v = Views.slack(d);
    const list = v.el.querySelector('.sk-msgs');
    const drawn = new Map();
    v.refresh = () => {
      added.forEach((m) => {
        if (drawn.has(m)) return;
        const el = SP.message(m);
        el.dataset.id = m.id;
        drawn.set(m, el);
        list.append(el);
      });
      list.scrollTop = list.scrollHeight;
    };
    v.reveal = (target) => {
      v.refresh();
      const el = target && list.querySelector(`[data-id="${target.message}"]`);
      if (!el) return;
      list.scrollTop = el.offsetTop - list.offsetTop - list.clientHeight / 2;
      el.classList.remove('ex-flash');
      void el.offsetWidth;
      el.classList.add('ex-flash');
    };
    v.focus = v.focusDraft;
    v.refresh();
    if (d.open) setTimeout(() => v.reveal(d.open), 0);
    return v;
  };

  const sample = (id, who, label, text, mention) => ({
    id,
    label,
    notification: { summary: `${SP.PEOPLE[who].name}, #design`, body: text, app: 'slack', when: 'now' },
    target: { channel: 'design', message: id },
    reply: true,
    message: { id, who, text, mention },
  });

  window.IslaApps.register({
    id: 'slack',
    view: 'app_slack',
    name: 'Slack',
    icon: 'assets/img/icons/slack.svg',
    keys: ['Super', 'A'],
    hint: 'Your workspaces in the island. Right-click the page or the draft for Isla\u2019s menu; **Super+A** again tucks it away.',
    say: (e) => (e.type === 'fixed' ? `Fixed to **${e.word}**.` : e.type === 'menu' ? 'Isla\u2019s own right-click menu, drawn over Slack.' : ''),
    samples: [
      sample('slack-priya', 'priya', 'A Slack message in #design', 'The invite screen is on staging. Can you take a look before the review?'),
      sample('slack-jonas', 'jonas', 'A Slack mention', 'can you check the copy on the empty state before 4?', true),
    ],
    deliver(s) {
      if (!added.some((m) => m.id === s.id)) added.push(Object.assign({ time: hm() }, s.message));
    },
    reply(s, text) {
      added.push({ id: s.id + '-r' + added.length, who: 'you', time: hm(), text });
    },
  });
})();
