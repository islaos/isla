// The explorer's apps: what the desk can open in the pill, its real keys, and the sample notifications each app can send.
// One manifest per app, registered by the app's own folder:
//
//   IslaApps.register({
//     id: 'discord',
//     view: 'discord',                    // its Isla.Views key; defaults to id
//     name: 'Discord',
//     icon: 'assets/img/icons/discord.svg',
//     keys: ['Super', 'G'],               // the bind in modules/hyprland.conf
//     samples: [{                         // the "Send a notification" menu
//       id: 'discord-dm',                 // unique across every app
//       label: 'A Discord DM',            // the menu row
//       notification: {...},              // Views.notification's d.notification
//       target: {...},                    // where reveal() lands for it
//       reply: true,                      // offers the banner's Reply chip
//     }],
//     deliver(sample) {},                 // puts the sample's message in the
//                                         // app's own data, once per sample id
//     reply(sample, text) {},             // adds the visitor's reply there
//     act(sample, label) {},              // optional: a banner chip other
//                                         // than Reply; true when handled
//                                         // (else the desk opens the app)
//     dock: false,                        // optional: left out of the dock
//   });
//
// The view, Isla.Views[view](d), takes d.open (a target or null) and
// d.onEvent({ type, ... }), and returns { el, w, h, radius, reveal(target),
// refresh() }: refresh() redraws from the app's data after a deliver or reply.
(function () {
  'use strict';

  const list = [];
  const byId = {};

  window.IslaApps = {
    list,
    byId,
    register(manifest) {
      if (!manifest || !manifest.id) throw new Error('IslaApps: a manifest needs an id');
      if (byId[manifest.id]) throw new Error(`IslaApps: '${manifest.id}' is registered twice`);
      const app = Object.assign({ keys: [], samples: [], deliver() {}, reply() {} }, manifest);
      byId[app.id] = app;
      list.push(app);
      return app;
    },
    // Every app's samples, in registration order, each with its app.
    samples: () => list.flatMap((app) => app.samples.map((sample) => ({ app, sample }))),
  };
})();
