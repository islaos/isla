// YouTube Music in the island: the glance, the app window (see frame/Window.jsx), toasts and the row menu; plus the story wrapper and script helpers.
import { useRef } from 'react';
import { useHistory } from '../../clock/history.js';
import { Hint } from '../../kit/core/Specimen.jsx';
import { Toast, toastSpec } from '../../kit/feedback/Toast.jsx';
import { ContextMenu } from '../../kit/menu/ContextMenu.jsx';
import { changesOf } from '../../pill/motion/deck.js';
import { revealAt } from '../../pill/motion/tween.js';
import { Desk, Island, islandAt } from '../../shell/launch/Island.jsx';
import { MediaGlance } from '../spotify/glance/MediaGlance.jsx';
import { menuItems } from '../spotify/spotify-menu.js';
import { Window } from './frame/Window.jsx';
import { ytAct } from './yt-act.js';
import { ytBase, ytSizeOf, ytSpec } from './yt-model.js';

export const ytStageWidth = 1000;

function ToastLayer({ state: st, time, top, act }) {
  const t = st.toast;
  if (!t) return null;
  const dwell = st.undo ? toastSpec.actionDwell : toastSpec.dwell;
  const shown = time >= t.at && time - t.at < dwell;
  return (
    <div
      style={{
        position: 'absolute',
        top,
        left: 0,
        right: 0,
        display: 'flex',
        justifyContent: 'center',
        zIndex: 4,
        pointerEvents: shown ? 'auto' : 'none',
      }}
    >
      <Toast
        key={t.at}
        shown={shown}
        appear
        text={t.text}
        glyph={t.glyph}
        tone={t.tone}
        action={st.undo && act.undo ? { label: 'Undo', onPress: act.undo } : undefined}
      />
    </div>
  );
}

// What the island holds, without its own island, desk, toast or menu:
// the glance (unless `glance` is false) and the app window. `body` is the
// island's current size from islandAt.
export function YtSurface({ history, time, state: st, act = {}, body, glance: withGlance = true }) {
  const glance = withGlance
    ? revealAt(
        changesOf(history, (s) => s.view === 'glance'),
        time,
        { delay: 120, inDuration: 220, outDuration: 120 },
      )
    : 0;
  const app = revealAt(
    changesOf(history, (s) => s.view === 'app'),
    time,
    { delay: 140, inDuration: 240, outDuration: 120 },
  );
  return (
    <>
      {glance > 0 ? (
        <div style={{ position: 'absolute', inset: 0, opacity: glance }}>
          <MediaGlance state={{ ...st, glance: 'compact' }} time={time} width={body.w} on={act.glance} />
        </div>
      ) : null}
      {app > 0 ? (
        <div
          inert={st.view !== 'app' ? true : undefined}
          style={{
            position: 'absolute',
            top: 0,
            left: (body.w - ytSpec.width) / 2,
            width: ytSpec.width,
            height: ytSpec.height,
            opacity: app,
          }}
        >
          <Window history={history} time={time} state={st} act={act} />
        </div>
      ) : null}
    </>
  );
}

// `history`, `time`, `state`; `act` from ytAct (empty for stills, or
// {forced} to pin a look); `stage` the menu's box; `height` the desk's.
export function YtStage({ history, time, state: st, act = {}, stage, height = 680 }) {
  const own = useRef(null);
  const ref = stage ?? own;
  const body = islandAt(history, time, ytSizeOf);
  const keys = (e) => e.key === 'Escape' && !st.menu && act.escape && (e.preventDefault(), act.escape());
  return (
    <Desk height={height} style={{ width: ytStageWidth, margin: '0 auto', borderRadius: 18 }}>
      <div ref={ref} onKeyDown={keys} style={{ position: 'absolute', inset: 0 }}>
        <Island body={body} label={`YouTube Music, ${st.view === 'glance' ? 'glance' : st.page}`}>
          <YtSurface history={history} time={time} state={st} act={act} body={body} />
        </Island>
        <ToastLayer state={st} time={time} top={body.h + 14} act={act} />
        <ContextMenu
          open={Boolean(st.menu)}
          x={st.menu?.x}
          y={st.menu?.y}
          bounds={st.menu?.bounds}
          items={menuItems(st)}
          label="Song actions"
          onTrigger={act.trigger}
          onClose={act.closeMenu}
        />
      </div>
    </Desk>
  );
}

// The story component: `script` ([{at, state}] patches over ytBase),
// `interactive`, `forced` ({scrub}), `height`, `caption`.
export function YtStory({ script, interactive = false, forced, height = 680, caption }) {
  const { history, time, state, send } = useHistory(script);
  const stage = useRef(null);
  const live = interactive ? ytAct(state, send, stage) : {};
  const act = {
    ...live,
    forced,
    glance: interactive ? { open: () => send({ view: 'app' }), toggle: live.toggle, next: live.next } : undefined,
  };
  return (
    <div style={{ display: 'grid', gap: 14, justifyItems: 'center', paddingBottom: 16 }}>
      <YtStage history={history} time={time} state={state} act={act} stage={stage} height={height} />
      {caption ? <Hint>{caption}</Hint> : null}
    </div>
  );
}

export const ytScript = (patch = {}, steps = []) => [{ at: 0, state: { ...ytBase, ...patch } }, ...steps];

export const ytStill = (patch, caption, extra = {}) => ({ args: { script: ytScript(patch), caption, ...extra } });

export const ytMenuAt = (item, x, y, height = 680) => ({ item, x, y, bounds: { width: ytStageWidth, height } });
