// Registers the Meeting glance: its rows, the waiting room card, the bubble mini and the quick actions (menu.js).
(function () {
  'use strict';

  const { Glances, h, glyph } = window.Isla;
  const M = window.IslaParts.meet;
  const ALERT = ['wait', 'start'];

  // MeetingMini.qml: in a call the green dot and the elapsed time; ended a
  // check and "15 min"; else a dot in the calendar colour and m:ss ("now"
  // once started). From T-2 to T+3 the dot pulses (`is-alert`).
  function mini(d) {
    const m = M.meetingOf(d);
    const lead = h('span', 'i-mmini-lead');
    const value = h('b', 'i-mmini-value');
    const node = h('span', 'i-mmini', [lead, value]);
    node.update = (o) => {
      Object.assign(m, o);
      const phase = m.phase;
      node.classList.toggle('is-alert', ALERT.includes(phase));
      node.dataset.phase = phase;
      lead.replaceChildren(phase === 'call' ? h('span', 'i-mrec') : phase === 'ended' ? glyph('check_circle', 'i-mok') : h('span', 'i-mdot'));
      lead.firstChild.style.setProperty('--tone', m.event.color);
      if (phase === 'call') value.textContent = m.lead > 0 ? 'in room' : M.clock(m.elapsed);
      else if (phase === 'ended') value.textContent = M.dur(m.endedMin);
      else value.textContent = m.lead > 0 ? M.clock(m.lead) : 'now';
    };
    node.update({});
    return node;
  }

  const run = (fn, ...args) => () => {
    if (fn) fn(...args);
  };

  // menu.js: before the call Join, Copy link, Snooze 5 min, Decline…, Open
  // in browser; in a call Copy link, Open in browser, Leave call.
  function actions(d) {
    const m = M.meetingOf(d);
    const link = 'meet.google.com/' + m.event.meetCode;
    const copy = { icon: 'copy', label: 'Copy link', hint: link, run: run(d.onCopy, 'https://' + link) };
    const browser = { icon: 'open', label: 'Open in browser', hint: 'Google Calendar', run: run(d.onOpen) };
    if (m.phase === 'call') return [copy, browser, { icon: 'phone_hangup', label: 'Leave call', run: run(d.onLeave) }];
    if (m.phase === 'ended') return [copy, browser];
    const later = M.hm(Date.now() + 5 * M.MIN);
    return [
      { icon: 'video', label: 'Join', hint: 'Super+Alt+J', run: run(d.onJoin) },
      copy,
      { icon: 'alarm', label: 'Snooze 5 min', hint: 'until ' + later, run: run(d.onSnooze, 5) },
      { icon: 'close', label: 'Decline…', hint: 'optional note', run: run(d.onDecline) },
      browser,
    ];
  }

  // d: the page's SAMPLE plus `phase` (see Views.glance_meeting).
  Glances.meeting = { label: 'Meeting', icon: 'video', row: 'glance_meeting', card: 'card_meeting', mini, actions };
})();
