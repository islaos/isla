// How far each layer of the island has come in at this moment: the views, the glance and banner, the peek, the Back button.
import { changesOf } from '../../pill/motion/deck.js';
import { revealAt } from '../../pill/motion/tween.js';
import { flightAt } from '../../shell/launch/Flier.jsx';
import { alive } from '../apps/shared.jsx';
import { notifHistory } from '../state.js';
import { backSpec } from './layers.jsx';

export function stageTimes(tl, time, notif) {
  const fly = flightAt(tl, time);
  const on = (view) => alive(tl, time, view);
  const nTl = notifHistory(tl);
  const nk = (view, delay = 120) =>
    revealAt(
      changesOf(nTl, (s) => s.view === view),
      time,
      { delay, inDuration: 240, outDuration: 110 },
    );
  const fresh = revealAt(
    changesOf(nTl, (s) => s.note === notif.note),
    time,
    { inDuration: 260, outDuration: 1 },
  );
  const peek = revealAt(
    changesOf(nTl, (s) => s.view === 'glance' && s.stack.length > 0),
    time,
    { delay: 160, inDuration: 220, outDuration: 120 },
  );
  const backK = revealAt(
    changesOf(tl, (s) => s.view === 'app'),
    time,
    { delay: backSpec.delay, inDuration: 200, outDuration: 110 },
  );
  return { fly, on, nk, fresh, peek, backK };
}
