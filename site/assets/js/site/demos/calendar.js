// The calendar demo: the Calendar glance at rest, then the meeting escalating on the pill, T-10 to the call and back.
(function () {
  'use strict';

  const { reduced } = window.Isla;
  const { $, $$, now, SAMPLE, stageIsland, onceVisible, meetClock } = window.IslaSite;
  const M = window.IslaParts.meet;
  const { island, stage, fit } = stageIsland('isla-calendar', 420);
  const status = $('#calendar-status');
  const steps = $$('[data-meet]');
  const leaveB = $('#calendar-leave');

  const event = M.meetingOf(SAMPLE).event;
  const clock = meetClock(event.start, event.end, reduced);
  let card = null; // null, 'meeting' (the waiting room) or 'calendar'
  let shownPhase = '';
  let restAfter = false; // the rest states show the day after the meeting

  const GROUP = { rest: 'next', arrive: 't10', count: 't10', wait: 'wait', start: 'wait', late: 'late', lateMin: 'late', call: 'call', ended: 'call' };
  // What the status line says as each phase begins.
  function phrases() {
    return {
      rest: 'The Calendar glance shows the next event. Click the pill for today and tomorrow.',
      arrive: 'Ten minutes before, the pill starts counting down.',
      count: 'Counting down to ' + M.hm(event.start) + '. Click the pill to open the waiting room early.',
      wait: 'Two minutes before, the waiting room opens by itself.',
      start: 'It started: Join pulses and the pill breathes.',
      late: 'Running late: the pill says by how much.',
      lateMin: 'Folded: the late meeting stays small on the pill.',
      call: 'In the call: the time in it and when it ends.',
      ended: 'Call over. Back to rest in 4 s.',
    };
  }
  const SAY = phrases();
  const say = (text) => (status.textContent = text);

  // After the meeting the glance moves on to the next event of the day.
  const LATER = { time: '16:30', end: '17:00', title: '1:1 with Noor', where: 'Google Meet', people: 2, accepted: 1 };
  function restData(after) {
    if (!after) return { next: SAMPLE.next, agenda: SAMPLE.agenda, lead: M.rel(event.start - clock.state.now) };
    const today = SAMPLE.agenda.today.map((e) => (e.title === event.title ? Object.assign({}, e, { done: true }) : e));
    const lead = M.rel(M.meetingOf({ next: LATER }).event.start - clock.state.now);
    return { next: LATER, agenda: Object.assign({}, SAMPLE.agenda, { today }), lead };
  }
  function defineRest(after) {
    const d = Object.assign({}, SAMPLE, { time: now(), onJoin: cardJoin, onOpenApp, onClose: closeCard }, restData(after));
    // 'compact': the island tucks back to it with the resting springs.
    island.define('compact', Object.assign({ view: 'glance_calendar' }, d));
    island.define('rest_card', Object.assign({ view: 'card_calendar' }, d));
  }
  // Join on the card: the meeting when it is still ahead, else only words.
  function cardJoin(e) {
    if (e && e.title === event.title && clock.phase() !== 'call') return join();
    closeCard();
    say('Join opens ' + (e ? e.title : 'the call') + ' in the browser, as the account it belongs to.');
  }

  const base = () => Object.assign({}, SAMPLE, { time: now() }, clock.model());
  function defineMeeting() {
    for (const phase of ['arrive', 'count', 'late', 'lateMin', 'call', 'ended']) {
      island.define('m_' + phase, Object.assign(base(), { view: 'glance_meeting', phase, onJoin: join, onDismiss: dismissLate }));
    }
    island.define('room', Object.assign(base(), { view: 'card_meeting', onJoin: join, onSnooze: snooze, onDecline: decline }));
  }

  function stateFor(phase) {
    if (card === 'calendar') return 'rest_card';
    if (card === 'meeting') return 'room';
    if (phase === 'rest') return 'compact';
    return phase === 'wait' || phase === 'start' ? 'm_count' : 'm_' + phase;
  }

  // A new phase: closes a card it does not keep, moves the rest glance on
  // after the meeting, says what happens and marks the stepper.
  function enterPhase(phase) {
    const keeps = card === 'meeting' ? ['arrive', 'count', 'wait', 'start'] : ['rest', 'call'];
    if (card && !keeps.includes(phase)) card = null;
    if (phase === 'rest' && clock.state.after !== restAfter) {
      restAfter = clock.state.after;
      defineRest(restAfter);
    }
    say(SAY[phase]);
    steps.forEach((b) => b.setAttribute('aria-pressed', String(b.dataset.meet === GROUP[phase])));
    leaveB.hidden = phase !== 'call';
    shownPhase = phase;
  }

  // Applies the clock: the auto-opened room, the state on the pill, the
  // live numbers and the breath at T0.
  function sync() {
    const phase = clock.phase();
    if (phase !== shownPhase) enterPhase(phase);
    if (clock.roomDue() && card === null) card = 'meeting';
    const state = stateFor(phase);
    if (island.current !== state) island.show(state);
    const view = island.views[state];
    if (view && view.update) view.update(clock.model());
    island.root.classList.toggle('is-meet-breath', phase === 'start' && state === 'room');
    island.body.setAttribute('aria-label', LABELS[state] || 'Meeting');
  }

  const LABELS = {
    compact: 'Calendar glance: open today and tomorrow',
    rest_card: 'Calendar card',
    m_arrive: 'Meeting: open the waiting room',
    m_count: 'Meeting: open the waiting room',
    m_late: 'Meeting started: open the waiting room',
    m_lateMin: 'Meeting started: open the waiting room',
    m_call: 'In call: open today and tomorrow',
    m_ended: 'Meeting ended: dismiss',
    room: 'Waiting room',
  };

  function go(fn, text) {
    card = null;
    fn();
    shownPhase = '';
    sync();
    if (text) say(text);
  }
  function join() {
    go(clock.join, 'Joined. In Isla, Join (or Super+Alt+J) opens the call in the browser.');
  }
  function onOpenApp() {
    say('Super+Shift+C opens the whole calendar: agenda, week and month.');
  }
  function snooze() {
    clock.snooze();
    card = null;
    sync();
    say('Snoozed: the waiting room comes back in a minute.');
  }
  function decline() {
    go(() => clock.rest(true), 'Declined. The glance moves on to the next event.');
  }
  function dismissLate() {
    clock.dismissLate();
    sync();
  }
  function closeCard() {
    if (card === 'meeting') clock.fold();
    card = null;
    sync();
  }

  // A click on the pill (Enter or Space with it focused): the glance's card,
  // the waiting room early, or dismissing the ended note.
  function activate() {
    const state = island.current;
    touched = true;
    if (state === 'compact' || state === 'm_call') card = 'calendar';
    else if (state === 'm_ended') return go(() => clock.rest(true));
    else if (state.startsWith('m_')) card = 'meeting';
    else return;
    sync();
  }

  const STEPS = { next: () => clock.rest(false), t10: clock.t10, wait: clock.waiting, late: clock.late, call: clock.inCall };
  let touched = false;

  // The stepper, the island's own click and keys, and a click outside.
  function wire() {
    steps.forEach((b) =>
      b.addEventListener('click', () => {
        touched = true;
        go(STEPS[b.dataset.meet]);
      })
    );
    leaveB.addEventListener('click', () => go(clock.leave));
    island.body.tabIndex = 0;
    island.body.setAttribute('role', 'group');
    island.body.addEventListener('click', (e) => e.target.closest('button') || activate());
    // Enter on the focused island joins while the waiting room shows.
    island.body.addEventListener('keydown', (e) => {
      if (e.target !== island.body || (e.key !== 'Enter' && e.key !== ' ')) return;
      e.preventDefault();
      if (island.current === 'room' && e.key === 'Enter') join();
      else activate();
    });
    // A click outside the island (not on the stepper) closes the open card.
    stage.addEventListener('click', (e) => card && !e.target.closest('.isla, figcaption') && closeCard());
    stage.addEventListener('keydown', (e) => e.key === 'Escape' && card && closeCard());
  }

  // The clock runs only while the stage is on screen.
  function runClock() {
    let timer = 0;
    let last = 0;
    const tick = () => {
      const t = performance.now();
      clock.advance(t - last);
      last = t;
      sync();
    };
    new IntersectionObserver(([entry]) => {
      clearInterval(timer);
      last = performance.now();
      if (entry.isIntersecting) timer = setInterval(tick, 100);
    }).observe(stage);
  }

  wire();
  runClock();

  defineRest(false);
  defineMeeting();
  sync();
  island.settle();
  fit();
  onceVisible(stage, () => {
    if (!reduced()) setTimeout(() => touched || go(clock.t10), 2400);
  });
})();
