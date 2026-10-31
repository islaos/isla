// Settings, Clipboard and privacy: the clipboard history, keeping copies, skipping password managers, Clear history, and the in-use dots on the pill (apps/settings/pages/privacy/).
(function () {
  'use strict';

  const st = window.IslaParts.st;

  const defaults = () => ({ history: true, secrets: true, dots: true, cleared: false });

  window.IslaParts.stPages.privacy = (c) => {
    const p = c.state('privacy', defaults);
    const clear = st.pill('Clear', { small: true, danger: true, key: 'clip-clear', disabled: p.cleared, onClick: () => {
      p.cleared = true;
      c.toast('Clipboard history cleared');
      c.redraw();
    } });
    const clip = st.group([
      st.switchRow({ glyph: 'clipboard', title: 'Clipboard history', sub: 'cliphist, 200 items, in ~/.cache', on: p.history, key: 'clip-history', onChange: (on) => (p.history = on) }),
      // A Nix option, shown and never switched here.
      st.switchRow({ title: 'Keep copies after the app closes', sub: 'wl-clip-persist, on in Nix (clipboardPersist)', on: true, off: true, onChange: () => {} }),
      st.switchRow({ title: 'Skip password managers', sub: 'Copies marked secret are never stored', on: p.secrets, key: 'clip-secrets', onChange: (on) => (p.secrets = on) }),
      st.row({ title: 'Clear history', sub: p.cleared ? 'Nothing kept yet' : 'Pinned items too', end: [clear] }),
    ]);
    const dots = st.group([
      st.switchRow({ title: 'Show in-use dots on the pill', sub: 'Microphone, camera and screen sharing', on: p.dots, key: 'dots', onChange: (on) => (p.dots = on) }),
    ]);
    return st.page([clip, dots]);
  };
})();
