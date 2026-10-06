// The Timer card: Timer, Stopwatch and Alarm tabs; the ring with Pause, +1 min and Reset.
(function () {
  'use strict';

  const { Views, h, glyph, rv } = window.Isla;
  const P = window.IslaParts.glance;

  // The stage advances `d.stopwatch.at` while it runs, as it does the timer.
  const stopwatchOf = (d) => (d.stopwatch = d.stopwatch || { at: 0, running: false });
  const alarmOf = (d) => (d.alarm = d.alarm || { time: '07:30', days: 'Weekdays', on: true });

  function timerPane(d) {
    const ring = P.ring(112, 1, 'g-ring-lg');
    const face = h('b', 'g-tnum');
    const label = h('span', 'i-dim');
    const ends = h('span', 'i-dim');
    const play = glyph('pause');
    const toggle = P.button('g-round g-round-accent', play, 'Pause', () => P.timer.toggle(d));
    const add = P.button('g-pillbtn', [glyph('plus'), '+1 min'], null, () => P.timer.add(d));
    const reset = P.button('g-round', glyph('restart'), 'Reset', () => P.timer.reset(d));
    const pane = h('div', 'g-timer-pane', [
      h('div', 'g-dial', [ring, h('div', 'g-dial-face', [face, label])]),
      h('div', 'g-timer-side', [ends, h('div', 'g-btns', [toggle, add, reset])]),
    ]);
    pane.update = (nd) => {
      const t = P.timerOf(nd);
      const run = P.running(t);
      ring.set(t.total ? t.left / t.total : 0);
      face.textContent = P.mmss(t.left);
      label.textContent = t.label;
      if (t.done) ends.textContent = t.label + ' done';
      else ends.textContent = run ? 'ends at ' + P.addMinutes(P.clock(nd), Math.ceil(t.left / 60)) : 'paused';
      P.setGlyph(play, run ? 'pause' : 'play');
      toggle.setAttribute('aria-label', run ? 'Pause' : t.idle ? 'Start' : 'Resume');
    };
    return pane;
  }

  function stopwatchPane(d) {
    const face = h('b', 'g-big g-tnum');
    const play = glyph('play');
    const toggle = P.button('g-round g-round-accent', play, 'Start', () => {
      const s = stopwatchOf(d);
      s.running = !s.running;
      P.changed(d, 'timer');
    });
    const reset = P.button('g-round', glyph('restart'), 'Reset', () => {
      Object.assign(stopwatchOf(d), { at: 0, running: false });
      P.changed(d, 'timer');
    });
    const pane = h('div', 'g-timer-pane g-pane-flat', [face, h('div', 'g-btns', [toggle, reset])]);
    pane.update = (nd) => {
      const s = stopwatchOf(nd);
      face.textContent = P.mmss(s.at);
      P.setGlyph(play, s.running ? 'pause' : 'play');
      toggle.setAttribute('aria-label', s.running ? 'Pause' : s.at ? 'Resume' : 'Start');
    };
    return pane;
  }

  function alarmPane(d) {
    const a = alarmOf(d);
    const sw = P.button('g-switch', h('i'), 'Alarm at ' + a.time, () => {
      a.on = !a.on;
      sw.setAttribute('aria-pressed', String(a.on));
    });
    sw.setAttribute('aria-pressed', String(a.on));
    const pane = h('div', 'g-timer-pane g-pane-flat', [
      h('div', 'g-alarm', [h('b', 'g-big g-tnum', a.time), h('span', 'i-dim', a.days)]),
      sw,
    ]);
    pane.update = () => {};
    return pane;
  }

  // Three tabs over three panes; only the chosen pane shows.
  function tabs(panes) {
    const names = ['Timer', 'Stopwatch', 'Alarm'];
    const bar = h('div', 'g-tabs');
    bar.setAttribute('role', 'tablist');
    const buttons = names.map((name, i) => {
      const b = P.button('g-tab', name, null, () => pick(i));
      b.setAttribute('role', 'tab');
      bar.append(b);
      return b;
    });
    function pick(i) {
      buttons.forEach((b, j) => b.setAttribute('aria-selected', String(i === j)));
      panes.forEach((p, j) => {
        p.classList.toggle('is-off', i !== j);
        p.inert = i !== j;
      });
    }
    pick(0);
    return bar;
  }

  Views.card_timer = (d) => {
    const t = P.timerOf(d);
    const panes = [timerPane(d), stopwatchPane(d), alarmPane(d)];
    const el = h('div', 'i-view-inner g-card', [
      P.cardHead({ icon: 'timer', title: 'Timer', sub: t.label + ', ' + P.mmss(t.total), onClose: d && d.onClose }),
      rv(tabs(panes), 100, '0.97'),
      P.box('g-timer-box', panes, 140),
    ]);
    const update = (nd) => panes.forEach((p) => p.update(nd));
    update(d);
    return { el, w: 420, radius: 34, update };
  };
})();
