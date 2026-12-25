// The installer's state machine: the phase, the answers, the clock and the moves between steps.
import { useEffect, useState } from 'react';
import { useClock } from '../clock/clock.js';
import { total } from './data/log.js';
import { blocker, initialState, stepAfter } from './data/state.js';

// `elapsed` pins the install clock for a still story.
export function useInstaller(first, initial, pinned) {
  const { time } = useClock();
  const [phase, setPhase] = useState(first);
  const [st, setSt] = useState({ ...initialState, ...initial });
  const set = (patch) => setSt((s) => ({ ...s, ...patch }));
  const go = (step, dir) => set({ step, dir });
  const elapsed = pinned ?? Math.max(0, time - (st.startedAt ?? time));
  const fail = st.failAt !== null && elapsed >= st.failAt;
  const next = () => {
    if (blocker(st)) return;
    if (st.step === 'summary') set({ step: 'installing', dir: 1, startedAt: time });
    else go(stepAfter(st.step, 1), 1);
  };
  const back = () => (st.step === 'language' ? setPhase('welcome') : go(stepAfter(st.step, -1), -1));
  const again = () => {
    setSt({ ...initialState, ...initial });
    setPhase('welcome');
  };
  useEffect(() => {
    if (pinned === undefined && st.step === 'installing' && !fail && elapsed >= total) go('done', 1);
  }, [elapsed, fail, st.step]);
  return { phase, setPhase, st, set, go, elapsed, time, next, back, again };
}
