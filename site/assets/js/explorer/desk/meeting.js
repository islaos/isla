// The meeting on the desk: the Meeting glance counting down on compressed time, the waiting room, Join the meeting (Super+Alt+J) opening Meet in Chrome, the call and its end.
(function () {
  'use strict';

  const { reduced } = window.Isla;
  const S = window.IslaSite;
  const X = window.IslaExplorer;
  const M = window.IslaParts.meet;
  const event = M.meetingOf(S.SAMPLE).event;
  const clock = S.meetClock(event.start, event.end, reduced);

  const SAY = {
    arrive: 'Ten minutes before, the pill starts counting down. Click it for the waiting room.',
    count: 'Counting down to ' + M.hm(event.start) + '. Click the pill to open the waiting room early.',
    wait: 'Two minutes before, the waiting room opens by itself. **Join** (Super+Alt+J) opens it in the browser.',
    start: 'It started: Join pulses and the pill breathes.',
    late: 'Running late: the pill says by how much. Join still works.',
    call: 'In the call: Meet is in Chrome and the In use dot sits after the clock. Click the pill to leave.',
    ended: 'Call over.',
  };

  // The camera and microphone are in use while the call lasts.
  function join() {
    clock.join();
    const chrome = X.win.byId('chrome');
    if (!chrome.open) X.win.open('chrome');
    chrome.body.meet();
    X.win.focus('chrome', true);
    X.set('inuse', true);
  }
  function leave() {
    clock.leave();
    X.set('inuse', false);
  }

  X.view('meeting', (ctx) => {
    const isl = ctx.island;
    let shown = '';
    let room = false;
    const data = () => Object.assign({}, S.SAMPLE, clock.model(), { time: S.now(), onJoin: () => (join(), (room = false), sync()), onSnooze: () => (clock.snooze(), (room = false)), onDecline: () => X.rest(), onLeave: leave });
    const stateOf = (phase) => (room ? 'card_meeting' : phase === 'wait' || phase === 'start' ? 'count' : phase === 'lateMin' ? 'late' : phase);
    function sync() {
      const phase = clock.phase();
      if (phase === 'rest') return X.rest();
      if (phase === 'ended' && X.state.inuse) X.set('inuse', false);
      if (clock.roomDue() && !room && shown !== 'card_meeting' && !clock.state.joinedAt) room = true;
      const st = stateOf(phase);
      if (st !== shown) {
        shown = st;
        X.grow(ctx, 'x-meet', Object.assign(data(), st === 'card_meeting' ? { view: 'card_meeting' } : { view: 'glance_meeting', phase: st }));
        X.say(SAY[phase] || SAY.count);
      }
      const v = isl.views['x-meet'];
      if (v && v.update) v.update(clock.model());
      isl.root.classList.toggle('is-meet-breath', phase === 'start' && room);
    }
    if (ctx.detail.join) {
      clock.waiting();
      join();
    } else if (ctx.detail.soon) clock.waiting();
    else if (clock.state.mode !== 'live' || clock.phase() === 'ended') clock.t10();
    ctx.every(() => {
      clock.advance(250);
      sync();
    }, 250);
    ctx.on(isl.body, 'click', (e) => {
      if (e.target.closest('button')) return;
      const phase = clock.phase();
      if (phase === 'call') return leave();
      if (!room) {
        room = true;
        sync();
      }
    });
    ctx.onEnd(() => isl.root.classList.remove('is-meet-breath'));
    sync();
    // Esc folds the waiting room until the next boundary, as the shell does.
    const fold = () => {
      room = false;
      clock.fold();
      sync();
      return true;
    };
    return { escape: () => room && fold() };
  });

  // Super+Alt+J: join the meeting starting now, from anywhere.
  X.meeting = { join: () => X.open('meeting', { join: true }) };
})();
