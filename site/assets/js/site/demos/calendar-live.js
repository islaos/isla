// The calendar demo's meeting clock: compressed time through the live phases (LiveCalendar's machine), driven by the stage.
(function () {
  'use strict';

  const MIN = 60000;
  // Virtual seconds per real second in each phase: the countdown races to
  // the waiting room, then slows so the start and the breath can be seen.
  const SPEED = { count: 24, wait: 6, start: 6 };
  const ARRIVE_MS = 5000;
  const ENDED_MS = 4000;

  // start, end: the meeting (ms). `reduced()`: time runs at its real pace.
  function meetClock(start, end, reduced) {
    const S = { mode: 'rest', after: false, now: start - 18 * MIN, real: 0, joinedAt: 0, endedAt: 0, endedMin: 0 };
    S.arriveUntil = 0;
    S.foldUntil = -Infinity;
    S.lateFolded = false;

    function phase() {
      if (S.mode !== 'live') return S.mode;
      if (S.joinedAt) return 'call';
      if (S.real < S.arriveUntil) return 'arrive';
      const lead = start - S.now;
      if (lead > 2 * MIN) return 'count';
      if (lead > 0) return 'wait';
      if (lead > -3 * MIN) return 'start';
      return S.lateFolded ? 'lateMin' : 'late';
    }

    // The waiting room opens by itself from T-2 to T+3 unless folded
    // (Esc or a click outside: until the next boundary; Snooze: 1 min).
    const roomDue = () => ['wait', 'start'].includes(phase()) && S.now >= S.foldUntil;

    function advance(dtMs) {
      const p = phase();
      S.real += dtMs;
      if (p === 'ended' && S.real >= S.endedAt + ENDED_MS) return rest(true);
      S.now += dtMs * (reduced() ? 1 : SPEED[p] || 1);
      if (p === 'call' && S.now >= end) leave();
    }

    function live(now) {
      Object.assign(S, { mode: 'live', now, joinedAt: 0, arriveUntil: 0, foldUntil: -Infinity, lateFolded: false });
    }
    function rest(after) {
      Object.assign(S, { mode: 'rest', after: !!after, now: after ? end + 5 * MIN : start - 18 * MIN, joinedAt: 0 });
    }
    function t10() {
      live(start - 10 * MIN);
      S.arriveUntil = S.real + ARRIVE_MS;
    }
    function inCall() {
      live(start + 4 * MIN);
      S.joinedAt = start + MIN;
    }
    // Joined early, the room waits for the start: the demo skips to 5 s
    // before it so "in room" turns into the elapsed time.
    function join() {
      if (S.mode !== 'live') live(start);
      S.now = Math.max(S.now, start - 5000);
      S.arriveUntil = 0;
      S.joinedAt = S.now;
    }
    function leave() {
      const from = Math.max(S.joinedAt, start);
      Object.assign(S, { mode: 'ended', endedAt: S.real, endedMin: Math.max(1, Math.round((S.now - from) / MIN)) });
    }

    // What the views read: ms to the start, ms in the call, ended minutes.
    const model = () => ({
      lead: start - S.now,
      elapsed: Math.max(0, S.now - Math.max(S.joinedAt, start)),
      endedMin: S.endedMin,
    });

    return {
      state: S,
      phase,
      roomDue,
      advance,
      model,
      rest,
      t10,
      inCall,
      join,
      leave,
      waiting: () => live(start - 45000),
      late: () => live(start + 3 * MIN),
      fold: () => (S.foldUntil = start - S.now > 0 ? start : start + 3 * MIN),
      snooze: () => (S.foldUntil = S.now + MIN),
      dismissLate: () => (S.lateFolded = true),
    };
  }

  window.IslaSite.meetClock = meetClock;
})();
