// The playground: one Isla island that composes every area's own components (the shell, its apps, the notification engine, Settings) on one master history, so a click anywhere runs the same flows the area stories show, in one place.
import { useEffect, useMemo, useRef } from 'react';
import { clock } from '../clock/clock.js';
import { useHistory } from '../clock/history.js';
import { stateAt } from '../pill/motion/frame.js';
import { IslaTheme, useIslaTheme } from '../theme/IslaTheme.jsx';
import { Wallpaper, useDemoHost } from './Demo.jsx';
import { Stage } from './stage/Stage.jsx';
import { initialState, schemePatch, themeOf, timelineOf } from './state.js';

// `demo` is the visitor's desk (wallpaper, hint bar, a theme the page can set); without it, the story's own developer panel.
export function Playground({ demo = false }) {
  const outer = useIslaTheme();
  const script = useMemo(() => [{ at: 0, state: initialState(outer.variant) }], []); // eslint-disable-line react-hooks/exhaustive-deps
  const { history, time, send } = useHistory(script);
  const tl = useMemo(() => timelineOf(history), [history]);
  const m = stateAt(tl, time);
  const variant = themeOf(m);
  const host = useDemoHost({
    enabled: demo,
    onTheme: (v) => send((cur) => ({ sub: { ...cur.sub, settings: { ...cur.sub.settings, ...schemePatch(cur, v) } } })),
  });

  // The Storybook toolbar's theme still works: a change there flips the island's own switch.
  const seen = useRef(outer.variant);
  useEffect(() => {
    if (seen.current === outer.variant) return;
    seen.current = outer.variant;
    send((cur) => ({ sub: { ...cur.sub, settings: { ...cur.sub.settings, ...schemePatch(cur, outer.variant) } } }));
  }, [outer.variant, send]);

  // Real time by default: the clock keeps running past any scripted end.
  useEffect(() => {
    if (!clock.get().playing && clock.get().time === 0) clock.play();
  }, []);

  return (
    <div style={{ position: 'absolute', inset: 0, display: 'flex', flexDirection: 'column' }}>
      <IslaTheme variant={variant}>
        {demo ? <Wallpaper variant={variant} /> : null}
        <Stage tl={tl} time={time} m={m} send={send} variant={variant} demo={demo} focused={host.focused} />
      </IslaTheme>
    </div>
  );
}
