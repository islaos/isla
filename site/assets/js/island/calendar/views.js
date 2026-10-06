// The Meeting glance's rows: one form per calendar phase (MeetingRow.qml), tall at T-10 and late, compact otherwise.
(function () {
  'use strict';

  const { Views, h, glyph, rv } = window.Isla;
  const M = window.IslaParts.meet;

  const text = (cls, value) => h('span', cls, value);
  const join = (d, size) => M.button('Join', { size, look: 'accent', icon: size === 'md' ? 'video' : null }, d.onJoin);

  // TitleLine.qml: the title 14.5 bold, elided, then the account mark.
  const titleLine = (m) => h('span', 'i-mtitle', [h('b', null, m.event.title), M.accountMark(m)]);

  // ArriveRow.qml (420 x 56): ring 38 with the minutes, the title over
  // "starts in 9:59 · Google Meet · 6 people", a small Join.
  function arrive(m, d) {
    const ring = M.ring(38, 3, m.event.color);
    const mins = text('i-mring-num');
    const line = text('i-mline');
    const row = h('div', 'i-marrive', [
      h('span', 'i-mring-box', [ring, h('span', 'i-mring-label', [mins, text('i-faint', 'min')])]),
      h('span', 'i-mlines', [titleLine(m), line]),
      join(d, 'sm'),
    ]);
    const refresh = (k) => {
      ring.set(k.lead / (10 * M.MIN));
      mins.textContent = String(Math.max(0, Math.ceil(k.lead / M.MIN)));
      line.textContent = `starts in ${M.clock(k.lead)} · ${k.event.where} · ${k.event.attendees.length} people`;
    };
    return { row, refresh, tall: true };
  }

  // CountRow.qml (32): ring 18, the nick, m:ss in the accent, the mark. Also
  // the folded waiting room at T-2 and T0.
  function count(m) {
    const ring = M.ring(18, 2.5, m.event.color);
    const left = text('i-mcount');
    const row = h('div', 'i-mrow', [ring, h('b', 'i-mnick', M.nick(m.event.title)), left, M.accountMark(m)]);
    const refresh = (k) => {
      ring.set(Math.max(0, k.lead) / (10 * M.MIN));
      left.textContent = k.lead > 0 ? M.clock(k.lead) : 'started ' + M.clock(-k.lead) + ' ago';
    };
    return { row, refresh };
  }

  // LateRow.qml (420 x 56): the danger clock tile, "started 3 min ago" in
  // danger, a pulsing Join and the x that folds it into the lateMin row.
  function late(m, d) {
    const when = text('i-mlate-when');
    const dismiss = M.button('', { size: 'x', look: 'ghost', icon: 'close', aria: 'Dismiss' }, d.onDismiss);
    const pulse = join(d, 'md');
    pulse.classList.add('is-pulse');
    const row = h('div', 'i-mlate', [
      h('span', 'i-mtile is-late', glyph('clock_alert')),
      h('span', 'i-mlines', [titleLine(m), h('span', 'i-mline', [when, ' · ' + m.event.where])]),
      pulse,
      dismiss,
    ]);
    const refresh = (k) => {
      when.textContent = 'started ' + M.rel(k.lead);
    };
    return { row, refresh, tall: true };
  }

  // LateMinRow.qml (32): dot, nick, "· started 11 min ago", the round Join.
  function lateMin(m, d) {
    const when = text('i-dim');
    const go = M.button('', { size: 'round', look: 'accent', icon: 'video', aria: 'Join' }, d.onJoin);
    const row = h('div', 'i-mrow is-tight', [dot(m), h('b', 'i-mnick', M.nick(m.event.title)), when, M.accountMark(m), go]);
    const refresh = (k) => {
      when.textContent = '· started ' + M.rel(k.lead);
    };
    return { row, refresh };
  }

  function dot(m) {
    const node = h('span', 'i-mdot');
    node.style.setProperty('--tone', m.event.color);
    return node;
  }

  // CallRow.qml (32): the breathing green dot, nick, elapsed in green, a
  // separator, "until 14:45". No mic: Isla cannot mute a Meet tab.
  function call(m) {
    const elapsed = text('i-melapsed');
    const row = h('div', 'i-mrow', [
      h('span', 'i-mrec'),
      h('b', 'i-mnick', M.nick(m.event.title)),
      elapsed,
      h('span', 'i-msep'),
      text('i-faint i-mtail', 'until ' + M.hm(m.event.end)),
    ]);
    const refresh = (k) => {
      elapsed.textContent = k.lead > 0 ? 'in room' : M.clock(k.elapsed);
    };
    return { row, refresh };
  }

  // EndedRow.qml (32): a green check, "<nick> ended" and "· 15 min".
  function ended(m) {
    const length = text('i-dim');
    const row = h('div', 'i-mrow', [glyph('check_circle', 'i-mok'), h('b', null, M.nick(m.event.title) + ' ended'), length]);
    const refresh = (k) => {
      length.textContent = '· ' + M.dur(k.endedMin);
    };
    return { row, refresh };
  }

  const FORMS = { arrive, count, wait: count, start: count, late, lateMin, call, ended };

  // d: the page's SAMPLE plus `phase` (arrive, count, wait, start, late,
  // lateMin, call, ended) and optional `lead`, `elapsed`, `endedMin`,
  // `onJoin`, `onDismiss`. `update(o)` takes new `lead`, `elapsed` or
  // `endedMin`; a compact row whose text grows calls `onResize`.
  Views.glance_meeting = (d) => {
    let m = M.meetingOf(d);
    const form = (FORMS[m.phase] || count)(m, d);
    form.row.classList.add('i-meet');
    form.refresh(m);
    const view = {
      el: h('div', 'i-view-inner', rv(form.row, 70, '0.94')),
      w: form.tall ? 420 : 'fit',
      h: form.tall ? 56 : 32,
      radius: form.tall ? 26 : 16,
      minW: 120,
      pad: 2,
      onResize: null,
      update(o) {
        const was = form.row.textContent.length;
        m = Object.assign(m, o);
        form.refresh(m);
        if (!form.tall && form.row.textContent.length !== was && view.onResize) view.onResize();
      },
    };
    return view;
  };
})();
