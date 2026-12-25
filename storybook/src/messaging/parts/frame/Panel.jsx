// The island as a web app panel: the rest pill morphing open to the app's size (WebAppView.qml), the page inset 10 at its zoom, and the regions that reveal in story time once it opens.
import { changesOf } from '../../../pill/motion/deck.js';
import { revealAt } from '../../../pill/motion/tween.js';
import { useIslaTheme } from '../../../theme/IslaTheme.jsx';
import { restSizeAt } from '../../../shell/closed/ClosedIsland.jsx';
import { RestRow } from '../../../shell/closed/RestRow.jsx';
import { now } from '../../../shell/data/fixtures.js';
import { Section } from '../../../shell/hub/parts/Section.jsx';
import { Island, islandAt } from '../../../shell/launch/Island.jsx';
import { frameSpec, panelBody, panels } from '../chat-spec.js';

const opened = (history) => changesOf(history, (s) => Boolean(s.open));

// The page stays mounted while open and 300 ms after it closes.
const pageAlive = (history, time) => revealAt(opened(history), time, { inDuration: 1, outDuration: 300 }) > 0;

// The island's body for `app` at `time`: the rest pill while closed, the
// panel while open, on PillMotion's springs either way.
export function usePanelBody(app, history, time) {
  const { fonts } = useIslaTheme();
  const rest = restSizeAt(history, fonts.font, now.clock);
  const { w, h } = panelBody(app);
  return islandAt(history, time, (st, t) => (st.open ? { activity: 'app', w, h, r: frameSpec.radius } : rest(t)));
}

// A block of the page revealed after the island opens: `delay` in ms,
// placed at `x`, `y` in page px. Section does the blur-and-scale reveal.
export function Region({ history, time, delay = frameSpec.delays.chat, label, origin = 'top', ...box }) {
  return (
    <Section
      changes={opened(history)}
      time={time}
      delay={delay}
      origin={origin}
      fromScale={0.97}
      label={label}
      {...box}
    />
  );
}

function RestLayer({ history, time, state, onOpen }) {
  const p = revealAt(
    changesOf(history, (s) => !s.open),
    time,
    { delay: 160, inDuration: 180, outDuration: 110 },
  );
  if (p <= 0) return null;
  return (
    <div
      aria-hidden={state.open ? true : undefined}
      onClick={onOpen}
      style={{ position: 'absolute', inset: 0, opacity: p, cursor: onOpen ? 'pointer' : 'default' }}
    >
      <RestRow history={history} time={time} state={state} clock={now.clock} />
    </div>
  );
}

// The page alone, inset in a body `body.w` wide: what a host with its own
// island and rest pill draws for `app`.
export function PanelPage({ app, body, children }) {
  const p = panels[app];
  const outer = panelBody(app);
  return (
    <div
      style={{
        position: 'absolute',
        top: frameSpec.inset,
        left: (body.w - outer.w) / 2 + frameSpec.inset,
        width: outer.w - 2 * frameSpec.inset,
        height: outer.h - 2 * frameSpec.inset,
      }}
    >
      <div style={{ position: 'relative', width: p.w, height: p.h, zoom: p.zoom }}>{children}</div>
    </div>
  );
}

// `app` picks the size, `children` is the page laid out in page px
// (panels[app].w by .h); `label` names the region; `onOpen` lets a click
// on the rest pill open the app in the Interactive stories.
export function Panel({ app, name, history, time, state, onOpen, children }) {
  const body = usePanelBody(app, history, time);
  return (
    <Island body={body} label={state.open ? `${name}, open in Isla` : 'Isla, at rest'}>
      <RestLayer history={history} time={time} state={state} onOpen={onOpen} />
      {pageAlive(history, time) ? (
        <PanelPage app={app} body={body}>
          {children}
        </PanelPage>
      ) : null}
    </Island>
  );
}
