// Isla Spotify in one island: the glance, the player, browse and lyrics sized by PillMotion's springs from one history, the cover that flies between them, the row menu and the toasts; plus the story wrapper.
import { useRef } from 'react';
import { useHistory } from '../../clock/history.js';
import { Hint } from '../../kit/core/Specimen.jsx';
import { Toast, toastSpec } from '../../kit/feedback/Toast.jsx';
import { ContextMenu } from '../../kit/menu/ContextMenu.jsx';
import { changesOf } from '../../pill/motion/deck.js';
import { revealAt } from '../../pill/motion/tween.js';
import { Desk, Island, islandAt } from '../../shell/launch/Island.jsx';
import { Browse } from './browse/Browse.jsx';
import { FlyingCover } from './FlyingCover.jsx';
import { MediaGlance } from './glance/MediaGlance.jsx';
import { Lyrics } from './lyrics/Lyrics.jsx';
import { Idle } from './player/Idle.jsx';
import { Player } from './player/Player.jsx';
import { spotifyAct } from './spotify-act.js';
import { menuItems } from './spotify-menu.js';
import { sizeOf, spotifyBase, spotifySpec } from './spotify-model.js';

export const stageWidth = 760;

// A view stays mounted while it shows and 300 ms after it leaves; the
// player and glance fade in after 120 ms so the island leads.
function fadeOf(history, time, view) {
  return revealAt(
    changesOf(history, (s) => s.view === view),
    time,
    { delay: 120, inDuration: 220, outDuration: 120 },
  );
}

function PlayerLayer({ history, time, state, width, act, forced }) {
  const k = fadeOf(history, time, 'player');
  if (k <= 0) return null;
  const on = act.player ?? {};
  return (
    <div
      aria-hidden={state.view !== 'player' ? true : undefined}
      inert={state.view !== 'player' ? true : undefined}
      style={{
        position: 'absolute',
        top: 0,
        left: (width - spotifySpec.width) / 2,
        width: spotifySpec.width,
        height: sizeOf(state).h,
        opacity: k,
      }}
    >
      {state.nothing ? (
        <Idle on={{ search: on.search, playLiked: act.playLiked }} />
      ) : (
        <Player state={state} time={time} on={on} forced={forced} />
      )}
    </div>
  );
}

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

// What the island holds, without its own island, desk, toast or menu: the
// glance (unless `glance` is false, for a host that shows its own rest
// pill), the player, browse, lyrics and the flying cover. `body` is the
// island's current size from islandAt.
export function SpotifySurface({ history, time, state: st, act = {}, forced, body, glance = true }) {
  const w = body.w;
  const alive = (view) =>
    revealAt(
      changesOf(history, (s) => s.view === view),
      time,
      { inDuration: 1, outDuration: 300 },
    ) > 0;
  const glanceK = glance ? fadeOf(history, time, 'glance') : 0;
  return (
    <>
      {glanceK > 0 ? (
        <div style={{ position: 'absolute', inset: 0, opacity: glanceK }}>
          <MediaGlance state={st} time={time} width={w} on={act.glance} />
        </div>
      ) : null}
      <PlayerLayer history={history} time={time} state={st} width={w} act={act} forced={forced} />
      {alive('browse') ? (
        <Browse
          history={history}
          time={time}
          state={st}
          width={w}
          on={act.browse}
          autoFocus={Boolean(act.browse) && st.view === 'browse'}
        />
      ) : null}
      {alive('lyrics') ? <Lyrics history={history} time={time} state={st} width={w} on={act.lyrics} /> : null}
      <FlyingCover history={history} time={time} state={st} bodyWidth={w} />
    </>
  );
}

// `history`, `time`, `state` from useHistory over spotifyBase; `act` from
// spotifyAct (empty for still stories); `stage` the menu's box; `forced`
// looks for still stories; `height` of the desk.
export function SpotifyStage({ history, time, state: st, act = {}, stage, forced, height = 560 }) {
  const own = useRef(null);
  const ref = stage ?? own;
  const body = islandAt(history, time, sizeOf);
  const keys = (e) => {
    if (e.key === 'Escape' && !st.menu && act.escape) (e.preventDefault(), act.escape());
  };
  return (
    <Desk height={height} style={{ width: stageWidth, margin: '0 auto', borderRadius: 18 }}>
      <div ref={ref} onKeyDown={keys} style={{ position: 'absolute', inset: 0 }}>
        <Island body={body} label={`Spotify, ${st.view}`}>
          <SpotifySurface history={history} time={time} state={st} act={act} forced={forced} body={body} />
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

// The story component: `script` ([{at, state}] patches over spotifyBase),
// `interactive`, `forced`, `height`, `caption`.
export function SpotifyStory({ script, interactive = false, forced, height = 560, caption }) {
  const { history, time, state, send } = useHistory(script);
  const stage = useRef(null);
  const act = interactive ? spotifyAct(state, send, stage) : {};
  return (
    <div style={{ display: 'grid', gap: 14, justifyItems: 'center', paddingBottom: 16 }}>
      <SpotifyStage
        history={history}
        time={time}
        state={state}
        act={act}
        stage={stage}
        forced={forced}
        height={height}
      />
      {caption ? <Hint>{caption}</Hint> : null}
    </div>
  );
}

// A script from spotifyBase with `patch`, then the `steps`.
export const spotifyScript = (patch = {}, steps = []) => [{ at: 0, state: { ...spotifyBase, ...patch } }, ...steps];

// A still story of `patch`.
export const spotifyStill = (patch, caption, extra = {}) => ({
  args: { script: spotifyScript(patch), caption, ...extra },
});

// A scripted menu on `item` opened at (`x`, `y`) on the desk.
export const menuAt = (item, x, y, height = 560) => ({ item, x, y, bounds: { width: stageWidth, height } });
