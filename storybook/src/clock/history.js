// A component's state over story time: a scripted history plus what the viewer does, folded at the clock's instant, and springs that follow it.
import { useCallback, useRef, useState } from 'react';
import { springAt } from '../motion/spring.js';
import { clock, useClock } from './clock.js';

// `script`: [{at, state}] in time order, each state a patch over the one
// before. Returns the state at the clock's time, the history as full
// states ({at, state}) and `send(patch)`, which records a change now and
// drops anything scripted after it, like recording over a tape. A
// function patch gets the latest state and returns the patch, so two
// sends in one event never overwrite each other.
export function useHistory(script) {
  const { time } = useClock();
  const [, redraw] = useState(0);
  const history = useRef(null);
  const source = useRef('');
  const scripted = useRef(null);
  // A script edited in the controls panel starts the history over. The
  // same array again (a host that holds its script still) is not read twice.
  if (scripted.current !== script) {
    scripted.current = script;
    const key = JSON.stringify(script);
    if (source.current !== key) {
      source.current = key;
      history.current = fold(script);
    }
  }
  const send = useCallback((patch) => {
    const now = clock.get().time;
    const kept = history.current.filter((entry) => entry.at <= now);
    const current = kept[kept.length - 1]?.state ?? {};
    const change = typeof patch === 'function' ? patch(current) : patch;
    history.current = [...kept, { at: now, state: { ...current, ...change } }];
    redraw((n) => n + 1);
  }, []);
  const entries = history.current;
  const current = [...entries].reverse().find((entry) => entry.at <= time) ?? entries[0];
  return { state: current?.state ?? {}, history: entries, time, send };
}

function fold(script) {
  let state = {};
  return script.map(({ at, state: patch }) => {
    state = { ...state, ...patch };
    return { at, state };
  });
}

// A spring that chases `select(state)` through the history, at the clock's
// time: the same value on every replay of the same history.
export function useSpringOf(history, select, params) {
  const { time } = useClock();
  const changes = history.map((entry) => ({ at: entry.at, target: select(entry.state) }));
  return springAt(changes, time, params).value;
}
