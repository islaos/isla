// The whole shell in one island: at rest, the hub, an app launched from its tile and the launcher, sized by PillMotion's springs from one history, with its right click menus and toasts.
import { useRef } from 'react';
import { Toast, toastSpec } from '../../kit/feedback/Toast.jsx';
import { ContextMenu } from '../../kit/menu/ContextMenu.jsx';
import { changesOf } from '../../pill/motion/deck.js';
import { revealAt } from '../../pill/motion/tween.js';
import { useIslaTheme } from '../../theme/IslaTheme.jsx';
import { restSizeAt } from '../closed/ClosedIsland.jsx';
import { RestRow } from '../closed/RestRow.jsx';
import { appPages } from '../data/shell-state.js';
import { now } from '../data/fixtures.js';
import { HubSheet, hubSize } from '../hub/Hub.jsx';
import { AppView, appSize } from '../launch/AppView.jsx';
import { Flier, flightAt } from '../launch/Flier.jsx';
import { Desk, Island, islandAt } from '../launch/Island.jsx';
import { Launcher } from '../launcher/Launcher.jsx';
import { launcherSize } from '../launcher/launcher-model.js';
import { menuItems } from './shell-actions.js';

// A view's content stays mounted while it shows and 300 ms after it
// leaves, so its own reveal can play out.
const alive = (history, time, view) =>
  revealAt(
    changesOf(history, (s) => s.view === view),
    time,
    { inDuration: 1, outDuration: 300 },
  ) > 0;

function sizer(history, family) {
  const rest = restSizeAt(history, family, now.clock);
  const sizes = { hub: hubSize, app: appSize, launcher: launcherSize };
  return (st, t) => (sizes[st.view] ?? (() => rest(t)))(st);
}

// The rest row leaves fast (110 ms) and comes back once the island is
// nearly closed (proposed: 180 ms in, after a 160 ms delay).
export function RestLayer({ history, time, state, act }) {
  const p = revealAt(
    changesOf(history, (s) => s.view === 'rest'),
    time,
    { delay: 160, inDuration: 180, outDuration: 110 },
  );
  if (p <= 0) return null;
  return (
    <div aria-hidden={state.view !== 'rest' ? true : undefined} style={{ position: 'absolute', inset: 0, opacity: p }}>
      <RestRow history={history} time={time} state={state} clock={now.clock} onPick={act.pick} />
    </div>
  );
}

export function restProps(st, act) {
  if (!act.open || st.view !== 'rest') return {};
  return {
    role: 'button',
    tabIndex: 0,
    'aria-label': 'Isla. Enter opens the hub, slash opens search',
    onPointerEnter: () => act.hover(true),
    onPointerLeave: () => act.hover(false),
    onClick: () => act.open('hub'),
    // PillInput.qml: a right click lists the glance's actions at the pointer, a middle click jumps to Home. Without handlers the browser's own menu stays out of the way.
    onContextMenu: (e) => (act.pillMenu ? act.pillMenu(e) : e.preventDefault()),
    onMouseDown: (e) => e.button === 1 && e.preventDefault(),
    onAuxClick: (e) => e.button === 1 && act.pillHome?.(e),
    onKeyDown: (e) => {
      if (e.key === 'ContextMenu' || (e.shiftKey && e.key === 'F10')) return act.pillMenu?.(e);
      if (e.key === 'Enter' || e.key === ' ') (e.preventDefault(), act.open('hub'));
      if (e.key === '/') (e.preventDefault(), act.open('launcher'));
    },
    style: { cursor: 'pointer' },
  };
}

// Escape steps back one level: the app to the hub, the hub to rest. A
// press on the desk closes whatever is open.
function escapeFrom(st, act) {
  return (e) => {
    if (e.key !== 'Escape' || st.menu || !act.open) return;
    if (st.view === 'app') act.back();
    else if (st.view === 'hub') act.open('rest');
  };
}

function ToastLayer({ state: st, time, top, act }) {
  const t = st.toast;
  const dwell = st.undo ? toastSpec.actionDwell : toastSpec.dwell;
  if (!t) return null;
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
        zIndex: 3,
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

// `history`, `time`, `state` from useHistory over shellBase; `act` from
// shellAct for the Interactive stories; `stage` a ref for the menus'
// box; `width` and `height` the desk's (fixed, so a scripted menu lands
// on the same spot in every frame).
export function Shell({ history, time, state: st, act = {}, stage, width = 760, height = 640 }) {
  const { fonts } = useIslaTheme();
  const own = useRef(null);
  const ref = stage ?? own;
  const body = islandAt(history, time, sizer(history, fonts.font));
  const p = flightAt(history, time);
  const w = body.w;
  const on = (view) => alive(history, time, view);
  return (
    <Desk height={height} style={{ width, margin: '0 auto', borderRadius: 18 }}>
      <div
        ref={ref}
        onPointerDown={(e) => e.target === e.currentTarget && st.view !== 'rest' && act.open?.('rest')}
        onKeyDown={escapeFrom(st, act)}
        style={{ position: 'absolute', inset: 0 }}
      >
        <Island body={body} label={`Isla, ${st.view === 'rest' ? 'at rest' : st.view}`} bodyProps={restProps(st, act)}>
          <RestLayer history={history} time={time} state={st} act={act} />
          {on('hub') ? (
            <HubSheet history={history} time={time} state={{ ...st, flying: p > 0.002 }} width={w} act={act} />
          ) : null}
          {on('app') && st.app ? (
            <AppView
              history={history}
              time={time}
              app={st.apps.find((a) => a.id === st.app) ?? { name: st.app }}
              page={appPages[st.app]}
              width={w}
              onBack={act.back}
              onNew={act.newItem}
            />
          ) : null}
          {on('launcher') ? (
            <Launcher
              history={history}
              time={time}
              state={st}
              width={w}
              act={act.launcher}
              autoFocus={Boolean(act.launcher)}
            />
          ) : null}
          <Flier state={st} p={p} width={w} />
        </Island>
        <ToastLayer state={st} time={time} top={body.h + 14} act={act} />
        <ContextMenu
          open={Boolean(st.menu)}
          x={st.menu?.x}
          y={st.menu?.y}
          bounds={st.menu?.bounds}
          items={menuItems(st)}
          label="Actions"
          onTrigger={act.trigger}
          onClose={act.closeMenu}
        />
      </div>
    </Desk>
  );
}
