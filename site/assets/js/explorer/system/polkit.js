// The administrator prompt (polkit) on the desk: every monitor dims, the card says who asks, Details says what; any password allows it here.
(function () {
  'use strict';

  const { h } = window.Isla;
  const X = window.IslaExplorer;
  const K = X.kit;

  const TIDY = {
    title: 'tidy-disks wants to mount the filesystem',
    sub: 'Started from Tidy Disks. Type your password to allow it.',
    details: [
      ['Action', 'org.freedesktop.udisks2.filesystem-mount-system'],
      ['Program', 'tidy-disks-1.4/bin/tidy-disks'],
      ['Identity', 'Alex Rivera (alex), you'],
    ],
  };

  // Shows the prompt over the dimmed desk in layer `ctx`; `done(allowed)`.
  function prompt(ctx, ask, done) {
    const dim = ctx.layer('ex-dim', true);
    let open = false;
    const finish = (ok) => {
      dim.remove();
      done(ok);
    };
    const draw = () => {
      const kids = [
        K.head('shield_lock', ask.title, ask.sub || 'Type your password to allow it.'),
        K.row({ icon: null, title: 'Details', cls: 'xs-link', run: () => ((open = !open), draw()) }),
        open && K.group(ask.details.map(([t, s]) => K.row({ title: t, sub: s }))),
        K.field('Password', (v) => (v ? finish(true) : X.say('Type any password: nothing leaves this page.')), true),
        K.buttons([{ label: 'Cancel', run: () => finish(false) }, { label: 'Authenticate', cls: 'pri', run: () => finish(true) }]),
      ];
      // Not an island state: its reveal shows at once (`is-shown`).
      const el = window.Isla.Views.ex_card({ kids, w: 460 }).el;
      dim.replaceChildren(h('div', 'xs-card xs-pk is-shown', el));
      const field = el.querySelector('input');
      if (field && !ctx.phone) field.focus({ preventScroll: true });
    };
    draw();
    return { cancel: () => finish(false) };
  }

  X.view('polkit', (ctx) => {
    const p = prompt(ctx, TIDY, (ok) => {
      X.rest();
      X.say(ok ? 'Allowed: Tidy Disks mounted the drive.' : 'Refused: nothing changed.');
    });
    ctx.say('An app asks for your password: every monitor dims and the prompt says who asks. **Details** says what. Cancel or Esc refuses.');
    return { escape: () => (p.cancel(), true) };
  });
  X.polkit = prompt;
})();
