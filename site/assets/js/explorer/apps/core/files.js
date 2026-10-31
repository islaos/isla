// Isla Files on the desk (Super+E): the Desk grown out of the pill on the sample folders, opened at a folder by a screenshot's Folder or a recording.
(function () {
  'use strict';

  const { Views } = window.Isla;

  // The Desk registers with the shared file store, so it is built once;
  // the desk keeps the view and shows it again.
  Views.app_files = (d) => {
    const X = window.IslaExplorer;
    const v = Views.files({ onStatus: (t) => X.say(t), onDismiss: () => d.onEvent({ type: 'close' }) });
    v.reveal = (target) => (target && target.path ? v.go('~/' + target.path) : v.browse());
    v.refresh = () => {};
    v.escape = () => false;
    if (d.open) v.reveal(d.open);
    else v.browse();
    return v;
  };

  window.IslaApps.register({
    id: 'files',
    view: 'app_files',
    name: 'Isla Files',
    icon: 'assets/img/icons/files.svg',
    keys: ['Super', 'E'],
    hint: 'Sample folders. Right-click a file, press **Space** for Quick Look, or start typing to search. **Super+E** tucks it away.',
    samples: [],
  });
})();
