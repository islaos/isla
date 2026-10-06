// The WhatsApp stage: the panel, its folded list and the chat switcher.
(function () {
  'use strict';

  const { reduced } = window.Isla;
  const { $, now, waChats, stageIsland, onceVisible } = window.IslaSite;
  const { island, stage, fit } = stageIsland('isla-whatsapp', 900);
  const toggle = $('#wa-toggle');
  const label = $('#wa-label');
  const foldBtn = $('#wa-fold');
  const foldLabel = $('#wa-fold-label');
  const switchBtn = $('#wa-switch');
  const status = $('#wa-status');
  let script = 0;
  island.define('compact', { minimal: true, time: now() });
  const wa = island.define('whatsapp', {
    chats: waChats(),
    current: 1,
    onEvent: (e) => {
      if (e.type === 'fold') {
        foldBtn.setAttribute('aria-pressed', e.folded ? 'true' : 'false');
        foldLabel.textContent = e.folded ? 'Unfold the list' : 'Fold the list';
        status.textContent = e.folded
          ? 'List folded. The four most recent chats sit in the header.'
          : 'List back. Sample chats, not real conversations.';
      } else if (e.type === 'switcher') {
        switchBtn.setAttribute('aria-pressed', e.open ? 'true' : 'false');
        if (e.open) status.textContent = 'Type a name, use the arrow keys, press Enter.';
      } else if (e.type === 'chat') {
        status.textContent = `Opened ${e.chat.name}.`;
      }
    },
  });
  island.show('compact');
  fit();
  const stopScript = () => clearTimeout(script);
  const set = (on) => {
    toggle.setAttribute('aria-pressed', on ? 'true' : 'false');
    label.textContent = on ? 'Close WhatsApp' : 'Open WhatsApp';
    foldBtn.disabled = !on;
    switchBtn.disabled = !on;
    if (!on) wa.closeSwitcher();
    island.show(on ? 'whatsapp' : 'compact');
    if (!on) status.textContent = 'Closed. WhatsApp keeps running, so messages still come in as notifications.';
  };
  toggle.addEventListener('click', () => {
    stopScript();
    set(island.current !== 'whatsapp');
  });
  foldBtn.addEventListener('click', () => {
    stopScript();
    wa.fold(!wa.folded);
  });
  switchBtn.addEventListener('click', () => {
    stopScript();
    if (wa.switcher) wa.closeSwitcher();
    else wa.openSwitcher(true);
  });
  island.body.addEventListener('pointerdown', stopScript);
  island.body.addEventListener('keydown', stopScript);
  island.body.addEventListener('click', () => {
    if (island.current === 'compact') {
      stopScript();
      set(true);
    }
  });
  onceVisible(stage, () => {
    script = setTimeout(() => {
      set(true);
      if (!reduced()) script = setTimeout(() => wa.fold(true), 2600);
    }, 500);
  });
})();
