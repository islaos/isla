// Explorer demos: Isla Files grown out of the pill, on the sample folders.
(function () {
  'use strict';

  const X = window.IslaExplorer;
  const grow = X.grow;

  // The Desk is built once (it registers with the shared file store) and
  // talks to whichever play shows it now.
  let cur = null;
  function files(ctx) {
    cur = ctx;
    const live = (fn) => (x) => cur && cur.live && fn(x);
    const v = grow(
      ctx,
      'x-files',
      ctx.island.views['x-files'] ? null : { view: 'files', onStatus: live((t) => cur.say(t)), onDismiss: live(() => cur.rest()) }
    );
    v.browse();
    // Quick Look, a sheet or the search close with the play.
    ctx.onEnd(() => v.browse());
    return v;
  }

  X.view(
    'files',
    (ctx) => {
      files(ctx);
      ctx.say('Sample folders. Right-click a file, press Space for Quick Look, or start typing to search.');
    },
    {
      phone: 'watch',
      watch: [
        (ctx) => (files(ctx), ctx.say('Isla Files grows out of the pill.'), 2200),
        (ctx) => (files(ctx).quickLook('kitchen_before.jpg'), ctx.say('Quick Look shows a file large.'), 2400),
        (ctx) => (files(ctx).print('lease_2026.pdf'), ctx.say('Print right from the folder.'), 2400),
      ],
    }
  );
})();
