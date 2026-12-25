// The stage's effects: the demo's first message, the shortcuts, the app taking the keyboard, the launcher's caret.
import { useEffect, useRef } from 'react';
import { demoKinds, useSeen } from '../Demo.jsx';
import { shortcutOf } from '../keys.js';
import { arrivalPatch } from '../state.js';

// A sample message from the next kind in turn, on the bar's button and once on its own, a few seconds after the desk is on screen and the island is at rest.
export function useDemoSample({ demo, stage, m, live, msend }) {
  const seen = useSeen(stage);
  const sent = useRef(0);
  const sample = () => msend((cur) => arrivalPatch(cur, demoKinds[sent.current++ % demoKinds.length]));
  useEffect(() => {
    if (!demo || sent.current > 0 || !seen || m.view !== 'rest') return undefined;
    const t = setTimeout(() => {
      if (sent.current === 0 && live.current.m.view === 'rest') sample();
    }, 4500);
    return () => clearTimeout(t);
  }, [demo, seen, m.view]); // eslint-disable-line react-hooks/exhaustive-deps
  return sample;
}

export function useShortcuts(live) {
  useEffect(() => {
    let clean = false;
    let single = 0;
    const down = (e) => {
      if (e.key === 'Meta') {
        clean = !e.repeat || clean;
        return;
      }
      if (e.metaKey) clean = false;
      const action = shortcutOf(e);
      if (!action || live.current.menuOpen) return;
      e.preventDefault();
      e.stopPropagation();
      live.current.run(action);
    };
    const up = (e) => {
      if (e.key !== 'Meta' || !clean) return;
      clean = false;
      // A single tap waits out the double-tap window, so a double tap opens
      // the hub without flashing the launcher first.
      if (single) {
        clearTimeout(single);
        single = 0;
        live.current.run('hubOpen');
        return;
      }
      single = setTimeout(() => {
        single = 0;
        live.current.run('launcher');
      }, 350);
    };
    const esc = (e) => {
      if (e.key === 'Escape' && !e.defaultPrevented) live.current.escape(e);
    };
    window.addEventListener('keydown', down, true);
    window.addEventListener('keyup', up, true);
    window.addEventListener('keydown', esc);
    return () => {
      clearTimeout(single);
      window.removeEventListener('keydown', down, true);
      window.removeEventListener('keyup', up, true);
      window.removeEventListener('keydown', esc);
    };
  }, []);
}

export function useAppFocus(stage, m) {
  useEffect(() => {
    if (m.view === 'app' && !stage.current?.contains(document.activeElement))
      stage.current?.focus({ preventScroll: true });
  }, [m.view, m.app]);
}

export function useLauncherCaret(stage, m) {
  useEffect(() => {
    if (m.view !== 'launcher') return undefined;
    let frame = 0;
    let tries = 0;
    const seek = () => {
      const field = stage.current?.querySelector('input');
      if (field && document.activeElement !== field) field.focus({ preventScroll: true });
      if (tries++ < 60) frame = requestAnimationFrame(seek);
    };
    seek();
    return () => cancelAnimationFrame(frame);
  }, [m.view]);
}
