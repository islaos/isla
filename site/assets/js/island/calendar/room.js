// The Meeting glance's card: the calendar's waiting room (WaitingRoom.qml), 420 wide, radius 34.
(function () {
  'use strict';

  const { Views, h, glyph, rv } = window.Isla;
  const M = window.IslaParts.meet;

  // RoomHead.qml: the tinted tile, title over its line, the count column
  // ("1:48" over "to start"; from T0 "started" above "0:42").
  function head(m) {
    const tile = h('span', 'i-mtile', glyph('video'));
    tile.style.setProperty('--tone', m.event.color);
    const sub = `${m.event.where} · ${M.first(m.event.organizer.name)} organizes · ${m.event.accountLabel}`;
    const num = h('b', 'i-mroom-num');
    const above = h('span', 'i-mroom-label');
    const below = h('span', 'i-mroom-label');
    const node = h('div', 'i-mroom-head', [
      tile,
      h('span', 'i-mlines', [h('b', 'i-mroom-title', m.event.title), h('span', 'i-mline', sub)]),
      h('span', 'i-mroom-count', [above, num, below]),
    ]);
    const refresh = (k) => {
      num.textContent = M.clock(Math.abs(k.lead));
      above.textContent = k.lead > 0 ? '' : 'started';
      below.textContent = k.lead > 0 ? 'to start' : '';
    };
    return { node, refresh };
  }

  // The copy button turns into a green check for 1.5 s.
  function copyButton(m, d) {
    const b = M.button('', { size: 'x', look: 'ghost', icon: 'copy', aria: 'Copy link' }, () => {
      const link = 'https://meet.google.com/' + m.event.meetCode;
      if (navigator.clipboard) navigator.clipboard.writeText(link).catch(() => {});
      b.firstChild.textContent = window.Isla.G.check;
      b.classList.add('is-done');
      b.setAttribute('aria-label', 'Link copied');
      clearTimeout(b.timer);
      b.timer = setTimeout(() => {
        b.firstChild.textContent = window.Isla.G.copy;
        b.classList.remove('is-done');
        b.setAttribute('aria-label', 'Copy link');
      }, 1500);
      if (d.onCopy) d.onCopy(link);
    });
    return b;
  }

  // RoomBlock.qml: who accepted and the RSVP counts, the Meet code with
  // copy, the account the browser opens as.
  function block(m, d) {
    return h('div', 'i-mroom-block', [
      h('div', 'i-mroom-rsvp', [M.faces(m.event, 5), h('span', null, M.rsvpSummary(m.event))]),
      h('div', 'i-mroom-code', [
        glyph('video_outline', 'i-mroom-ic i-dim'),
        h('span', 'i-mroom-link', [h('span', 'i-faint', 'meet.google.com/'), h('b', null, m.event.meetCode)]),
        copyButton(m, d),
      ]),
      h('div', 'i-mroom-acct', [glyph('open', 'i-mroom-ic'), 'Opens in the browser as ' + m.event.account]),
    ]);
  }

  // RoomActions.qml: Join (pulses from T0), Snooze 1 min, Decline.
  function actions(d) {
    const joinB = M.button('Join', { size: 'lg', look: 'accent', icon: 'video' }, d.onJoin);
    joinB.classList.add('is-grow');
    const node = h('div', 'i-mroom-acts', [
      joinB,
      M.button('Snooze 1 min', { size: 'lg' }, d.onSnooze),
      M.button('Decline', { size: 'lg', look: 'ghost' }, d.onDecline),
    ]);
    return { node, joinB };
  }

  // d: the page's SAMPLE plus optional `lead` (ms to the start) and the
  // callbacks `onJoin`, `onSnooze`, `onDecline`, `onCopy(link)`.
  // `update(o)` takes a new `lead`.
  Views.card_meeting = (d) => {
    const m = M.meetingOf(Object.assign({ phase: 'wait' }, d));
    const top = head(m);
    const acts = actions(d);
    const refresh = () => {
      top.refresh(m);
      acts.joinB.classList.toggle('is-pulse', m.lead <= 0);
    };
    refresh();
    const el = h('div', 'i-view-inner i-mroom', [rv(top.node, 60), rv(block(m, d), 110), rv(acts.node, 160)]);
    return {
      el,
      w: 420,
      radius: 34,
      update(o) {
        Object.assign(m, o);
        refresh();
      },
    };
  };
})();
