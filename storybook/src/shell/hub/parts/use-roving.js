// Roving focus for one hub section (HubKeys.qml): Tab enters the section on its last focused item, the arrows move inside it, Home and End jump to its ends.
import { useRef, useState } from 'react';

// `count` items in rows of `cols`. `item(i)` gives a ref, the tabIndex and
// capture listeners, so the items' own focus and key handlers still run.
export function useRoving(count, cols = count) {
  const refs = useRef([]);
  const [at, setAt] = useState(0);
  const current = Math.max(0, Math.min(at, count - 1));
  const move = (i) => {
    const next = Math.max(0, Math.min(count - 1, i));
    setAt(next);
    refs.current[next]?.focus();
  };
  const item = (i) => ({
    ref: (el) => {
      refs.current[i] = el;
    },
    tabIndex: i === current ? 0 : -1,
    onFocusCapture: () => setAt(i),
    onKeyDownCapture: (e) => {
      const rows = cols < count ? { ArrowDown: cols, ArrowUp: -cols } : {};
      const d = { ArrowRight: 1, ArrowLeft: -1, ...rows, Home: -i, End: count - 1 - i }[e.key];
      if (d === undefined || e.shiftKey || e.altKey) return;
      e.preventDefault();
      move(i + d);
    },
  });
  return { item, at: current };
}
