// Tier B previews of the session: the lock card (Super+L), the 10 s countdown of Log out, Restart and Shut down, and the administrator prompt (polkit).
(function () {
  'use strict';

  const X = window.IslaExplorer;
  const { Views, h, glyph } = window.Isla;

  // The polkit dialog: title `t`, line `s`, Details `det`, `n` dots.
  Views.ex_pk = (d) =>
    Views.ex_page({
      w: 460,
      cls: 'xs-pk',
      k: [['h', 'shield_lock', d.t, d.s || 'Type your password to allow it.'], ['p', 'Details', 'xs-link'], d.det && ['g', ...d.det], ['f', 'Password', d.n], ['b', ['Cancel', 'Authenticate'], 'pri']],
    });

  // A step: `data` (or what it returns) on the island as `name`.
  const S = (data, say, hold, name) => (ctx) => {
    ctx.island.define(name || 'x-sys', Object.assign({ view: 'ex_page' }, typeof data === 'function' ? data() : data));
    ctx.island.show(name || 'x-sys');
    if (say) ctx.say(say);
    return hold || 2000;
  };

  const lock = (field, n, say) => (ctx) => {
    const now = new Date();
    const clock = h('div', 'xs-clock', [h('b', null, now.toTimeString().slice(0, 5)), now.toLocaleDateString('en-US', { weekday: 'long', month: 'long', day: 'numeric' })]);
    const k = [['x', clock], ['f', field, n, 1], ['p', 'Caps Lock is off', 'xs-c'], ['g', 'xs-foot', ['p', '3 notifications hidden', 0, 'bell_outline'], ['m', [['sleep', 'Suspend'], ['restart', 'Restart'], ['power', 'Shut down']]]]];
    ctx.scrim = ctx.scrim || ctx.layer('xs-scrim');
    return S({ w: 460, r: 40, cls: 'xs-lock', k }, say, 1600)(ctx);
  };
  X.script('lock', [lock('Password', 0, 'The island grows into the lock card.'), lock('Password', 9), lock('Unlocking', 0, 'Notifications show only as a count.')]);

  const tick = (n) => (ctx) => {
    const el = ctx.island.views['x-sys'].el;
    el.querySelector('b').textContent = n;
    el.querySelector('.xs-ring').style.setProperty('--v', n * 10 + '%');
    return n > 7 ? 1000 : 1800;
  };
  function countdown(id, t, s, n, line) {
    const card = () => ({ cls: 'xs-cd', k: [['x', h('div', 'xs-ring', n ? glyph(n) : null)], ['x', h('div', 'xs-cdt', [t + ' in ', h('b', null, 10), ' s'])], ['p', line], ['b', ['Cancel', t + ' now'], id === 'logout' ? 'pri' : 'bad']] });
    X.script(id, [S({ view: 'ex_power', s }, 'Session actions ask first.', 1500, 'x-pow'), (ctx) => (ctx.layer('ex-dim'), S(card, 'Cancel or Esc stops it.', 1000)(ctx)), tick(9), tick(8), tick(7)]);
  }
  countdown('logout', 'Log out', 2, 0, 'Your apps close and Hyprland exits.');
  countdown('reboot', 'Restart', 3, 'restart', 'Your apps close and the computer starts again.');
  countdown('poweroff', 'Shut down', 4, 'power', 'Your apps close and the computer turns off.');

  const DET = [
    ['Action', 'org.freedesktop.udisks2.filesystem-mount-system'],
    ['Program', 'tidy-disks-1.4/bin/tidy-disks'],
    ['Process', 'pid 48213, from tidy-disks'],
    ['Identity', 'Alex Rivera (alex), you'],
  ].map((r) => ['r', 0, r[0], r[1]]);
  const pk = (det, n, say) => (ctx) => {
    ctx.pk = ctx.pk || ctx.layer('ex-dim is-shown', true);
    ctx.pk.replaceChildren(h('div', 'xs-card', Views.ex_pk({ t: 'tidy-disks wants to mount the filesystem', s: 'Started from Tidy Disks. Type your password to allow it.', det, n }).el));
    ctx.say(say);
    return 1800;
  };
  X.script('polkit', [pk(0, 0, 'Every monitor dims; the prompt says who asks.'), pk(DET, 0, '**Details** says what and from where.'), pk(DET, 8, 'Cancel or Esc refuses.')]);
})();
