// The stories' one clock: story time in seconds, played, paused or scrubbed from the timeline bar, never read from the wall clock directly.
import { useSyncExternalStore } from 'react';

const listeners = new Set();
let state = { time: 0, playing: true, rate: 1, end: 0 };
let frame = 0;
let lastNow = 0;

function set(patch) {
  state = { ...state, ...patch };
  state.end = Math.max(state.end, state.time);
  for (const listener of listeners) listener();
  schedule();
}

// Advances story time by the real frame time times the rate. A stalled
// frame (a hidden tab) counts as 1/30 s, as Isla's springs do.
function tick(now) {
  frame = 0;
  const dt = lastNow ? Math.min((now - lastNow) / 1000, 1 / 30) : 0;
  lastNow = now;
  if (state.playing) set({ time: state.time + dt * state.rate });
}

function schedule() {
  if (state.playing && !frame) frame = requestAnimationFrame(tick);
  if (!state.playing) lastNow = 0;
}

export const clock = {
  get: () => state,
  subscribe(listener) {
    listeners.add(listener);
    return () => listeners.delete(listener);
  },
  play: () => set({ playing: true }),
  pause: () => set({ playing: false }),
  seek: (time) => set({ time: Math.max(0, time), playing: false }),
  rate: (rate) => set({ rate }),
  // A new story: time 0 and playing, or frozen at `frozenAt` (the
  // `islaTime` global, so a link always opens on the same frame).
  reset(frozenAt, end = 0) {
    state = { ...state, time: frozenAt ?? 0, playing: frozenAt == null, end: Math.max(end, frozenAt ?? 0) };
    set({});
  },
};

export function useClock() {
  return useSyncExternalStore(clock.subscribe, clock.get);
}
