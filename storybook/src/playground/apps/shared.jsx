// What every playground app shares: the hub as the place closing leads to, a fade for a view's layer, and how long a view stays mounted.
import { changesOf } from '../../pill/motion/deck.js';
import { revealAt } from '../../pill/motion/tween.js';

// What closing an app does to the master state: back to the hub.
export const toHub = { view: 'hub', launchFrom: null, menu: null };

export const Fade = ({ history, time, view, children, delay = 120 }) => {
  const p = revealAt(
    changesOf(history, (s) => s.view === view),
    time,
    { delay, inDuration: 200, outDuration: 110 },
  );
  if (p <= 0) return null;
  return <div style={{ position: 'absolute', inset: 0, opacity: p }}>{children}</div>;
};

export const alive = (history, time, view) =>
  revealAt(
    changesOf(history, (s) => s.view === view),
    time,
    { inDuration: 1, outDuration: 300 },
  ) > 0;
