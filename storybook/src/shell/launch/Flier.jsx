// The launch's shared element (proposed): the app's icon leaves its tile in the hub and flies to the open app's header on a spring while the island morphs, and flies back on close.
import { AppIcon } from '../../kit/identity/AppIcon.jsx';
import { springAt } from '../../motion/spring.js';
import { changesOf } from '../../pill/motion/deck.js';
import { appSpot } from '../hub/Hub.jsx';
import { rowIconSpot } from '../launcher/launcher-model.js';
import { appIconSpot } from './AppView.jsx';

// A touch slower than the island's growing height (0.5 / 0.72) and less
// bouncy, so the icon lands just after the body settles.
export const flightSpring = { response: 0.52, dampingFraction: 0.82 };

// 0 in its tile, 1 in the app header; past 1 while it overshoots.
export function flightAt(history, time) {
  return springAt(
    changesOf(history, (st) => (st.view === 'app' ? 1 : 0)),
    time,
    flightSpring,
  ).value;
}

const mix = (a, b, p) => a + (b - a) * p;

// Where the icon starts (and returns to): the hub tile, the launcher's
// result row, or, when the app closes straight to rest, the header
// itself, so it fades in place instead of flying into a closing island.
function homeOf(state, i) {
  if (state.launchFrom === 'direct') return appIconSpot;
  if (state.view !== 'app' && state.view !== 'hub') return appIconSpot;
  if (state.launchFrom === 'launcher') return rowIconSpot(state.launchSel ?? 0);
  return i >= 0 ? appSpot(state, i) : { x: -16, y: 0, size: 32 };
}

// `state` the shell's ({view, app, apps, launchFrom, launchSel}); `p`
// from flightAt; `width` the body's current width. Drawn above the
// sheets, inside the body's clip. `settle` fades the icon out as it
// lands (and back in as it leaves), for hosts whose app brings its own
// header; `to` replaces the landing spot; a `launchFrom` of 'direct'
// (a notification's press) fades in place instead of flying.
export function Flier({ state, p, width, settle = false, to = appIconSpot }) {
  if (p < 0.002) return null;
  const i = state.apps.findIndex((a) => a.id === state.app);
  const app = state.apps[i] ?? { id: state.app, name: 'App', glyph: 0, tone: 0 };
  const from = homeOf(state, i);
  const fade = (from === appIconSpot ? Math.min(1, p) : 1) * (settle && p > 0.6 ? Math.max(0, (1 - p) / 0.4) : 1);
  const size = mix(from.size, to.size, p);
  const tile = Math.max(0, Math.min(1, p * 1.6 - 0.3));
  const box = { position: 'absolute', inset: 0, display: 'flex' };
  return (
    <div
      aria-hidden="true"
      data-probe="flier"
      style={{
        position: 'absolute',
        left: width / 2,
        top: 0,
        width: size,
        height: size,
        transform: `translate(${mix(from.x, to.x, p)}px, ${mix(from.y, to.y, p)}px)`,
        opacity: fade,
        zIndex: 5,
      }}
    >
      <span style={{ ...box, opacity: 1 - tile }}>
        <AppIcon app={app} size={size} variant="mono" />
      </span>
      <span style={{ ...box, opacity: tile }}>
        <AppIcon app={app} size={size} variant="tile" />
      </span>
    </div>
  );
}
