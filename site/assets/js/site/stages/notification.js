// The notification stage: a queue of banners, held while the pointer is on.
(function () {
  'use strict';

  const { reduced } = window.Isla;
  const { $, now, NOTES, stageIsland, onceVisible } = window.IslaSite;
  const { island, stage, fit } = stageIsland('isla-notification', 440);
  const status = $('#notification-status');
  const again = $('#notification-again');
  let index = 0;
  let timer = 0;
  let held = false;
  island.define('compact', { time: now() });
  const present = () => {
    clearTimeout(timer);
    if (index >= NOTES.length) {
      island.show('compact');
      status.textContent = 'All caught up. The pill tucked back in.';
      again.hidden = false;
      return;
    }
    island.define('notification', {
      notification: Object.assign({ waiting: NOTES.length - 1 - index, when: 'now' }, NOTES[index]),
      interactive: true,
      onAction: (label) => {
        status.textContent = `${label}. ${NOTES.length - 1 - index > 0 ? 'Next in the queue.' : ''}`;
        index++;
        present();
      },
    });
    island.show('notification');
    if (!reduced()) {
      timer = setTimeout(function tick() {
        if (held) {
          timer = setTimeout(tick, 1000);
          return;
        }
        index++;
        present();
      }, 7000);
    }
  };
  island.show('compact');
  fit();
  island.body.addEventListener('pointerenter', () => (held = true));
  island.body.addEventListener('pointerleave', () => (held = false));
  island.body.addEventListener('focusin', () => (held = true));
  island.body.addEventListener('focusout', () => (held = false));
  again.addEventListener('click', () => {
    again.hidden = true;
    index = 0;
    status.textContent = 'Act on the banner to see the queue move.';
    present();
    const first = $('.is-shown .i-n-action', island.body);
    if (first) first.focus({ preventScroll: true });
  });
  onceVisible(stage, () => setTimeout(present, reduced() ? 0 : 400));
})();
