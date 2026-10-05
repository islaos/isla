// The attach stage: the Files picker over an open WhatsApp chat.
(function () {
  'use strict';

  const { reduced } = window.Isla;
  const { $, now, waChats, stageIsland, onceVisible } = window.IslaSite;
  const { island, stage, fit } = stageIsland('isla-attach', 900);
  const toggle = $('#attach-toggle');
  const label = $('#attach-label');
  const status = $('#attach-status');
  const say = (text) => (status.textContent = text);
  let script = 0;
  const chats = [
    {
      name: 'Marina',
      initials: 'M',
      tone: '#355f80',
      time: '21:36',
      preview: 'And the hall, I want to see where the sofa goes',
      sub: 'online',
      thread: [
        { text: 'How was the visit? Is it the one?', time: '21:31' },
        { text: 'It is! Signed the lease this morning', time: '21:33', out: true },
        { text: 'Send me the photos of the new place', time: '21:36' },
        { text: 'And the hall, I want to see where the sofa goes', time: '21:36' },
      ],
    },
    ...waChats().filter((c) => c.name !== 'Marina'),
  ];
  const wa = island.define('whatsapp', {
    chats,
    current: 0,
    folded: true,
    h: 460,
    onAttach: () => (pick.isOpen ? cancel() : open(true)),
  });
  const plus = () => $('.wa-attach', wa.el);
  const mark = (on) => {
    wa.setAttaching(on);
    toggle.setAttribute('aria-pressed', on ? 'true' : 'false');
    label.textContent = on ? 'Cancel' : 'Attach files';
  };
  const pick = window.Isla.Files.picker({
    width: 900,
    previewHost: () => wa.el,
    onStatus: say,
    onCancel: () => {
      mark(false);
      say('Cancelled. WhatsApp is still open, right where it was.');
      plus().focus({ preventScroll: true });
    },
    onAttach: (list) => {
      mark(false);
      wa.send({ media: list.map((n) => () => window.Isla.Files.thumb(n)), time: now() });
      say(`Attached ${list.length} in the order you picked ${list.length === 1 ? 'it' : 'them'}. WhatsApp never closed.`);
      plus().focus({ preventScroll: true });
      const reply = list.some((n) => n.kind === 'video') ? 'The hall is perfect for the sofa' : 'Love the light in there';
      setTimeout(() => wa.send({ out: false, text: reply, time: now() }), reduced() ? 0 : 1400);
    },
  });
  island.root.append(pick.el);
  function open(focus) {
    clearTimeout(script);
    pick.open(focus);
    mark(true);
    say('Only what this chat takes, newest first. Space picks, P previews, Enter attaches.');
  }
  function cancel() {
    clearTimeout(script);
    pick.close();
    mark(false);
    say('Cancelled. WhatsApp is still open, right where it was.');
  }
  // The scripted run: open the picker and pick three files in order.
  function demo() {
    open(false);
    if (reduced()) return;
    const names = ['kitchen_before.jpg', 'walkthrough.mp4', 'paint_samples.png'];
    const step = (i) => {
      if (i >= names.length || !pick.isOpen) return say('Three picks, numbered in order. Attach 3 sends them; WhatsApp stays open.');
      pick.select(names[i]);
      script = setTimeout(() => step(i + 1), 650);
    };
    script = setTimeout(() => step(0), 900);
  }
  island.show('whatsapp');
  fit();
  island.settle();
  toggle.addEventListener('click', () => (pick.isOpen ? cancel() : open(true)));
  stage.addEventListener('pointerdown', () => clearTimeout(script));
  onceVisible(stage, () => {
    script = setTimeout(demo, 700);
  });
})();
