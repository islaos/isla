// The session on the desk: the lock card (Super+L), Suspend, Turn off monitors, the 10 s countdowns of Log out, Restart and Shut down, and Emergency restart.
(function () {
  'use strict';

  const { h } = window.Isla;
  const X = window.IslaExplorer;
  const K = X.kit;

  // LockCard.qml: the clock, the password field, the hidden count and the
  // session buttons. Any password unlocks this desk.
  function lockCard(ctx, note) {
    const now = new Date();
    const clock = h('div', 'xs-clock', [h('b', null, now.toTimeString().slice(0, 5)), now.toLocaleDateString('en-US', { weekday: 'long', month: 'long', day: 'numeric' })]);
    const unlock = (v) => {
      if (!v) return X.say('Type any password and press Enter: this desk unlocks for anything.');
      X.set('locked', false);
      X.rest();
      X.say('Unlocked. **Super+L** locks again.');
    };
    const hidden = X.notify.unread ? window.IslaApps.list.reduce((n, a) => n + X.notify.unread(a.id), 0) : 0;
    return K.show(ctx, 'x-lock', [
      clock,
      K.field('Password', unlock, true),
      K.p(note || 'Caps Lock is off', 'xs-c'),
      h('div', 'i-cc-group xs-foot', [
        K.p(hidden ? hidden + ' notifications hidden' : 'No notifications', 0, 'bell_outline'),
        K.big([
          { icon: 'sleep', label: 'Suspend', run: () => X.open('suspend') },
          { icon: 'restart', label: 'Restart', run: () => X.open('reboot') },
          { icon: 'power', label: 'Shut down', run: () => X.open('poweroff') },
        ]),
      ]),
    ], { w: 460, r: 40, cls: 'xs-lock' });
  }

  X.view('lock', (ctx) => {
    ctx.layer('xs-scrim');
    X.set('locked', true);
    ctx.onEnd(() => X.set('locked', false));
    lockCard(ctx, ctx.detail.note);
    ctx.say('Locked: the island grows into the lock card, notifications only as a count. Type any password and press Enter.');
    return { escape: () => true };
  });

  // A black screen any key or click wakes: Suspend (then the lock card)
  // and Turn off monitors (Super+Shift+O).
  function dark(ctx, then, line) {
    const black = ctx.layer('ex-black', true);
    ctx.island.root.classList.add('is-off');
    ctx.onEnd(() => ctx.island.root.classList.remove('is-off'));
    let armed = false;
    ctx.later(() => (armed = true), 400);
    const wake = () => armed && then();
    ctx.on(black, 'pointerdown', wake);
    ctx.on(document, 'keydown', wake);
    ctx.say(line);
    return { escape: () => (wake(), true) };
  }
  X.view('suspend', (ctx) => dark(ctx, () => X.open('lock', { note: 'Woke from sleep' }), 'Locked first, then asleep. Click the screen or press any key to wake it.'));
  X.view('monitors-off', (ctx) => dark(ctx, () => (X.rest(), X.say('Awake again. **Super+Shift+O** turns them off.')), 'The monitors are off. Any key or the mouse wakes them.'));

  // SessionView.qml: the ring counts 10 s down; Cancel or Esc stops it, the
  // button does it now. At 0 the screen goes dark, then the desk comes back.
  const ACTIONS = {
    logout: ['Log out', 0, 'Your apps close and Hyprland exits.', 'pri'],
    reboot: ['Restart', 'restart', 'Your apps close and the computer starts again.', 'bad'],
    poweroff: ['Shut down', 'power', 'Your apps close and the computer turns off.', 'bad'],
  };
  function countdown(id) {
    const [title, icon, line, cls] = ACTIONS[id];
    return (ctx) => {
      ctx.layer('ex-dim');
      let n = 10;
      const num = h('b', null, '10');
      const ring = h('div', 'xs-ring', icon ? window.Isla.glyph(icon) : null);
      const done = () => {
        ctx.cancel(t);
        X.open('monitors-off');
        X.say(`${title}: done, in Isla. Here the desk comes back when you click.`);
      };
      K.show(ctx, 'x-session', [ring, h('div', 'xs-cdt', [title + ' in ', num, ' s']), K.p(line), K.buttons([{ label: 'Cancel', run: () => (X.rest(), X.say(title + ' cancelled.')) }, { label: title + ' now', cls, run: done }])], { cls: 'xs-cd' });
      const t = ctx.every(() => {
        n -= 1;
        num.textContent = n;
        ring.style.setProperty('--v', n * 10 + '%');
        if (!n) done();
      }, 1000);
      ctx.say(`${title} asks first: 10 seconds, **Cancel** or Esc stops it.`);
    };
  }
  Object.keys(ACTIONS).forEach((id) => X.view(id, countdown(id)));

  // Ctrl+Alt+Backspace: the island restarts; a locked screen stays locked.
  X.view('emergency', (ctx) => {
    const root = ctx.island.root;
    root.classList.add('is-off');
    ctx.later(() => {
      root.classList.remove('is-off');
      X.rest();
      X.say('The island restarted in about a second. Your windows never noticed; a locked screen would have stayed locked.');
    }, ctx.reduced() ? 200 : 900);
    ctx.say('Restarting the island.');
  });
})();
