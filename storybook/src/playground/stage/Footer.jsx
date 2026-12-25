// Under the desk: the visitor's hint bar in the demo, the developer panel in a story.
import { DemoHints } from '../Demo.jsx';
import { DevPanel } from '../DevPanel.jsx';
import { arrivalPatch, initialState, schemePatch } from '../state.js';

export function Footer({ demo, m, msend, variant, focused, sample }) {
  return demo ? (
    <DemoHints view={m.view} focused={focused} onNotify={sample} onReset={() => msend(() => initialState(variant))} />
  ) : (
    <DevPanel
      variant={variant}
      onNotify={(id) => msend((cur) => arrivalPatch(cur, id))}
      onReset={() => msend(() => initialState(variant))}
      onTheme={() =>
        msend((cur) => ({
          sub: {
            ...cur.sub,
            settings: { ...cur.sub.settings, ...schemePatch(cur, variant === 'dark' ? 'light' : 'dark') },
          },
        }))
      }
    />
  );
}
