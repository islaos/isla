// Settings, Lock and idle: Lock after, Turn off monitors after, Lock before sleep, Apps can keep the screen awake, and Preview the lock screen (apps/settings/pages/lockidle/).
(function () {
  'use strict';

  const { h } = window.Isla;
  const st = window.IslaParts.st;

  const defaults = () => ({ lockAfter: 600, offAfter: 300, beforeSleep: true, appsAwake: true });

  window.IslaParts.stPages.lockidle = (c) => {
    const p = c.state('lockidle', defaults);
    const lock = st.seg('Lock after', [[300, '5 min'], [600, '10 min'], [1800, '30 min'], [0, 'Never']], p.lockAfter, (v) => (p.lockAfter = v), 'lock-after');
    const off = st.seg('Turn off monitors after', [[60, '1 min'], [300, '5 min'], [0, 'Never']], p.offAfter, (v) => (p.offAfter = v), 'off-after');
    const idle = st.group([
      st.row({ title: 'Lock after', sub: 'With no input', end: [lock] }),
      st.row({ title: 'Turn off monitors after', sub: 'With no input, locked or not', end: [off] }),
      st.switchRow({ title: 'Lock before sleep', on: p.beforeSleep, key: 'before-sleep', sub: (on) => (on ? 'Suspend always locks first' : 'The computer wakes up unlocked'), onChange: (on) => (p.beforeSleep = on) }),
      st.switchRow({
        title: 'Apps can keep the screen awake', on: p.appsAwake, key: 'apps-awake',
        sub: (on) => (on ? 'Videos, calls and games that ask for it' : 'Players and browsers no longer hold it; Keep awake and systemd inhibitors still do'),
        onChange: (on) => (p.appsAwake = on),
      }),
    ]);
    // The lock screen is a fixed design; Preview locks for real, which the
    // desk plays as its lock screen.
    const preview = st.pill('Preview the lock screen', { glyph: 'lock', key: 'lock-preview', onClick: () => c.emit({ type: 'feature', id: 'lock' }) });
    const screen = st.group([
      st.caption('Lock screen'),
      st.hint('A fixed design: the clock, weather, media controls and the count of hidden notifications. Their content never shows while locked.'),
      h('div', 'st-pad is-wide', preview),
    ]);
    return st.page([idle, screen]);
  };
})();
