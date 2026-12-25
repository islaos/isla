// The settings screens in one island: rest, the Settings app, the Control center and a Bluetooth pairing request, sized by PillMotion's springs from one history, with the right click menus and toasts.
import { useRef } from 'react';
import { Toast, toastSpec } from '../../kit/feedback/Toast.jsx';
import { ContextMenu } from '../../kit/menu/ContextMenu.jsx';
import { changesOf } from '../../pill/motion/deck.js';
import { revealAt } from '../../pill/motion/tween.js';
import { useIslaTheme } from '../../theme/IslaTheme.jsx';
import { restSizeAt } from '../../shell/closed/ClosedIsland.jsx';
import { RestRow } from '../../shell/closed/RestRow.jsx';
import { now } from '../../shell/data/fixtures.js';
import { Desk, Island, islandAt } from '../../shell/launch/Island.jsx';
import { SettingsApp, settingsSize } from '../app/SettingsApp.jsx';
import { ControlCard } from '../control/ControlCard.jsx';
import { cardSize } from '../control/control-model.js';
import { networks } from '../data/fixtures.js';
import { attemptAt, joinTime } from '../data/settings-state.js';
import { PairingCard } from '../pairing/PairingCard.jsx';
import { pairingHeight, pairingSpec } from '../pairing/pairing-copy.js';
import { g } from '../parts/glyphs-extra.js';
import { FitDesk } from '../parts/FitDesk.jsx';
import { menuItems } from './menus.js';

export const deskSpec = { width: 1120, height: 730 };

// A view stays mounted while it shows and 300 ms after, so it can leave.
const alive = (history, time, view) =>
  revealAt(
    changesOf(history, (s) => s.view === view),
    time,
    { inDuration: 1, outDuration: 300 },
  ) > 0;

function sizer(history, family) {
  const rest = restSizeAt(history, family, now.clock);
  const sizes = {
    settings: settingsSize,
    control: cardSize,
    pairing: (st) => ({
      activity: 'app',
      w: pairingSpec.width,
      h: pairingHeight(st.pairing?.kind),
      r: pairingSpec.radius,
    }),
  };
  return (st, t) => (sizes[st.view] ?? (() => rest(t)))(st);
}

// Shell.jsx's rest layer: out in 110 ms, back in 180 after 160.
function RestLayer({ history, time, state, act }) {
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

// A surface fades in after the island has grown most of the way.
function Layer({ history, time, view, children }) {
  const p = revealAt(
    changesOf(history, (s) => s.view === view),
    time,
    { delay: 120, inDuration: 200, outDuration: 110 },
  );
  if (p <= 0) return null;
  return <div style={{ position: 'absolute', inset: 0, opacity: p }}>{children}</div>;
}

function restProps(st, act) {
  if (!act.live || st.view !== 'rest') return {};
  return {
    role: 'button',
    tabIndex: 0,
    'aria-label': 'Isla. Enter opens Settings, C opens the Control center',
    onClick: () => act.openSettings(),
    onKeyDown: (e) => {
      if (e.key === 'Enter' || e.key === ' ') (e.preventDefault(), act.openSettings());
      if (e.key === 'c') (e.preventDefault(), act.openControl('front'));
    },
    style: { cursor: 'pointer' },
  };
}

// Esc steps back: a Control center page to the front, then to rest; the
// app to rest; a pairing request declines.
function escapeFrom(st, act) {
  return (e) => {
    if (e.key !== 'Escape' || st.menu || !act.live) return;
    if (st.view === 'control' && st.cpage !== 'front') act.cpage('front');
    else if (st.view === 'pairing') act.decline();
    else if (st.view !== 'rest') act.open('rest');
  };
}

// The toast showing at `time`: the last one sent, or "Connected to"
// once a join lands (a refusal shows in the form, not as a toast).
export function toastAt(st, time) {
  const a = st.net.attempt;
  const joined =
    a && attemptAt(st.net, time) === 'joined'
      ? {
          text: `Connected to ${networks.find((n) => n.id === a.id)?.name}`,
          glyph: g.wifi,
          tone: 'success',
          at: a.at + joinTime,
        }
      : null;
  const t = st.toast;
  if (!t) return joined;
  return joined && joined.at > t.at ? joined : t;
}

function ToastLayer({ st, time, top }) {
  const t = toastAt(st, time);
  if (!t) return null;
  const shown = time >= t.at && time - t.at < toastSpec.dwell;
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
        pointerEvents: 'none',
      }}
    >
      <Toast key={t.at} shown={shown} appear text={t.text} glyph={t.glyph} tone={t.tone} />
    </div>
  );
}

function Surfaces({ history, time, st, act, w }) {
  const on = (view) => alive(history, time, view);
  return (
    <>
      <RestLayer history={history} time={time} state={st} act={act} />
      {on('settings') ? (
        <Layer history={history} time={time} view="settings">
          <SettingsApp history={history} time={time} state={st} act={act} width={w} />
        </Layer>
      ) : null}
      {on('control') ? (
        <Layer history={history} time={time} view="control">
          <ControlCard history={history} time={time} state={st} act={act} width={w} />
        </Layer>
      ) : null}
      {on('pairing') && st.pairing ? (
        <Layer history={history} time={time} view="pairing">
          <div
            style={{
              position: 'absolute',
              top: 0,
              bottom: 0,
              left: (w - pairingSpec.width) / 2,
              width: pairingSpec.width,
            }}
          >
            <PairingCard pairing={st.pairing} time={time} act={act} />
          </div>
        </Layer>
      ) : null}
    </>
  );
}

// `history`, `time`, `state` from useHistory over settingsBase; `act`
// settingsAct (live) or inert; `stage` a ref for the menu's box.
export function SettingsShell({ history, time, state: st, act, stage }) {
  const { fonts } = useIslaTheme();
  const own = useRef(null);
  const ref = stage ?? own;
  const body = islandAt(history, time, sizer(history, fonts.font));
  const d = deskSpec;
  return (
    <FitDesk width={d.width} height={d.height}>
      <Desk height={d.height} style={{ width: d.width, borderRadius: 18 }}>
        <div
          ref={ref}
          onPointerDown={(e) => e.target === e.currentTarget && st.view !== 'rest' && act.open('rest')}
          onKeyDown={escapeFrom(st, act)}
          style={{ position: 'absolute', inset: 0 }}
        >
          <Island
            body={body}
            label={`Isla, ${st.view === 'rest' ? 'at rest' : st.view}`}
            bodyProps={restProps(st, act)}
          >
            <Surfaces history={history} time={time} st={st} act={act} w={body.w} />
          </Island>
          <ToastLayer st={st} time={time} top={body.h + 14} />
          <ContextMenu
            open={Boolean(st.menu)}
            x={st.menu?.x}
            y={st.menu?.y}
            bounds={st.menu?.bounds}
            items={menuItems(st, act)}
            label="Actions"
            onTrigger={act.trigger}
            onClose={act.closeMenu}
          />
        </div>
      </Desk>
    </FitDesk>
  );
}
