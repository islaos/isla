// Settings, Power: the power mode, Keep awake and the session actions (control/power/).
(function () {
  'use strict';

  const { h } = window.Isla;
  const st = window.IslaParts.st;

  // services/power/power.js's words.
  const MODES = [
    ['power-saver', 'Power saver', 'leaf', 'Lower clocks and quieter fans.'],
    ['balanced', 'Balanced', 'balanced', 'The default for daily work.'],
    ['performance', 'Performance', 'speedometer', 'Full clocks for games and builds. The GPU stays awake.'],
  ];
  const AWAKE = [[30, '30 min'], [60, '1 h'], [120, '2 h'], [0, 'Until I turn it off']];
  // SessionGroup.qml, each a feature the desk plays (the lock screen, the
  // countdown card).
  const SESSION = [
    ['lock', 'Lock', 'lock', 'Super+L'],
    ['suspend', 'Suspend', 'power_sleep'],
    ['logout', 'Log out', 'logout'],
    ['reboot', 'Restart', 'restart'],
    ['poweroff', 'Shut down', 'power'],
  ];

  const defaults = () => ({ mode: 'balanced', awake: false, awakeFor: 60 });

  const span = (m) => (m < 60 ? m + ' min' : m % 60 ? Math.floor(m / 60) + ' h ' + (m % 60) + ' min' : m / 60 + ' h');
  function awakeLine(p) {
    if (!p.awake) return 'Off: the screen locks after 10 min idle';
    return p.awakeFor ? 'No lock and no monitors off for ' + span(p.awakeFor) + ' more' : 'No lock and no monitors off until you turn it off';
  }

  function modeGroup(c, p) {
    const buttons = MODES.map(([id, title, glyph]) => st.big({ glyph, title, selected: p.mode === id, key: 'mode-' + id, onClick: () => {
      p.mode = id;
      c.redraw();
    } }));
    const mode = MODES.find((m) => m[0] === p.mode);
    return st.group([st.caption('Power mode'), h('div', 'st-bigs', buttons), st.hint(mode[3])]);
  }

  function awakeGroup(c, p) {
    const sw = st.switchRow({ glyph: 'coffee', onTone: 'accent', title: 'Keep awake', on: p.awake, sub: () => awakeLine(p), key: 'awake', onChange: (on) => {
      p.awake = on;
      c.redraw();
    } });
    if (!p.awake) return st.group([sw]);
    const choice = st.seg('Keep awake for', AWAKE, p.awakeFor, (v) => {
      p.awakeFor = v;
      c.redraw();
    }, 'awake-for');
    return st.group([sw, st.row({ title: 'For', end: [choice] })]);
  }

  window.IslaParts.stPages.power = (c) => {
    const p = c.state('power', defaults);
    const session = SESSION.map(([id, title, glyph, keys]) => st.big({ glyph, title, keys, compact: true, tone: id === 'poweroff' ? 'danger' : null, onClick: () => c.emit({ type: 'feature', id }) }));
    return st.page([modeGroup(c, p), awakeGroup(c, p), st.group([st.caption('Session'), h('div', 'st-bigs is-five', session)])]);
  };
})();
