// Notifications on the island: the resting pill, the arriving glance with its stack, the banner and the history panel crossfading as the island springs between them, plus toasts, the quick actions menu, the story wrapper and script helpers.
import { useRef } from 'react';
import { useHistory } from '../clock/history.js';
import { Button } from '../kit/buttons/Button.jsx';
import { FocusRing, bare } from '../kit/core/Layers.jsx';
import { glyphs } from '../kit/core/glyphs.js';
import { usePressable } from '../kit/core/use-press.js';
import { Hint } from '../kit/core/Specimen.jsx';
import { Toast, toastSpec } from '../kit/feedback/Toast.jsx';
import { ContextMenu } from '../kit/menu/ContextMenu.jsx';
import { Glyph } from '../pill/content/bits.jsx';
import { stateAt } from '../pill/motion/frame.js';
import { changesOf } from '../pill/motion/deck.js';
import { revealAt } from '../pill/motion/tween.js';
import { Desk, Island, islandAt } from '../shell/launch/Island.jsx';
import { Banner } from './banner/Banner.jsx';
import { NoteGlance, StackPeek } from './banner/NoteGlance.jsx';
import { notifBase, notifSizeOf, notifSpec, timelineOf } from './data/notif-model.js';
import { HistoryPanel } from './history/HistoryPanel.jsx';
import { noteMenu } from './history/notes-menu.js';
import { notifAct } from './notif-act.js';

export const notifStageWidth = 760;

// The pill at rest: the clock, Do not disturb's glyph beside it when on;
// a press opens the panel (proposed here; today the panel opens from Home).
function Rest({ st, on }) {
  const { handlers, look } = usePressable({}, 'capsule');
  return (
    <button type="button" aria-label={`9:41${st.dnd ? ', Do not disturb on' : ''}. Open notifications`} onClick={on} {...handlers} style={{ ...bare, position: 'absolute', inset: 0, display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 6, cursor: 'pointer', borderRadius: 16, transform: `scale(${look.scale})` }}>
      <span style={{ fontSize: 14, fontWeight: 700, color: 'var(--isla-ink)', fontVariantNumeric: 'tabular-nums' }}>{notifSpec.rest.clock}</span>
      {st.dnd ? <Glyph code={glyphs.bellOff} size={14} color="var(--isla-inkDim)" /> : null}
      <FocusRing level={look.focus} radius={14} offset={-2} />
    </button>
  );
}

function Layer({ k, width, body, children, inert }) {
  if (k <= 0.001) return null;
  return (
    <div inert={inert ? true : undefined} style={{ position: 'absolute', top: 0, left: width ? (body.w - width) / 2 : 0, width: width ?? body.w, height: '100%', opacity: k, transform: `scale(${0.96 + 0.04 * k})`, transformOrigin: 'top center' }}>
      {children}
    </div>
  );
}

function ToastLayer({ st, time, top, undo }) {
  const last = useRef(null);
  if (st.toast) last.current = { ...st.toast, undo: Boolean(st.undo) };
  const t = last.current;
  if (!t) return null;
  const dwell = t.undo ? toastSpec.actionDwell : toastSpec.dwell;
  const shown = Boolean(st.toast) && time >= t.at && time - t.at < dwell;
  return (
    <div style={{ position: 'absolute', top, left: 0, right: 0, display: 'flex', justifyContent: 'center', zIndex: 4, pointerEvents: shown ? 'auto' : 'none' }}>
      <Toast shown={shown} text={t.text} glyph={t.glyph} action={t.undo ? { label: 'Undo', onPress: undo ?? (() => {}) } : undefined} />
    </div>
  );
}

// `history`, `time`; `act` from notifAct (empty for stills); `forced`
// ({hot}) for the banner's hover look; `stage` the menu's box.
export function NotifStage({ history, time, act = {}, forced, stage, height = 460 }) {
  const own = useRef(null);
  const ref = stage ?? own;
  const tl = timelineOf(history);
  const st = stateAt(tl, time);
  const body = islandAt(tl, time, notifSizeOf);
  const k = (view, delay = 120) => revealAt(changesOf(tl, (s) => s.view === view), time, { delay, inDuration: 240, outDuration: 110 });
  const fresh = revealAt(changesOf(tl, (s) => s.note === st.note), time, { inDuration: 260, outDuration: 1 });
  const peek = revealAt(changesOf(tl, (s) => s.view === 'glance' && s.stack.length > 0), time, { delay: 160, inDuration: 220, outDuration: 120 });
  const keys = (e) => e.key === 'Escape' && !st.menu && act.escape && (e.preventDefault(), act.escape());
  return (
    <Desk height={height} style={{ width: notifStageWidth, maxWidth: '100%', margin: '0 auto', borderRadius: 18 }}>
      <div ref={ref} onKeyDown={keys} style={{ position: 'absolute', inset: 0 }}>
        <StackPeek count={st.stack?.length ?? 0} body={body} shown={peek} />
        <Island body={body} label={`Notifications, ${st.view}`}>
          <Layer k={k('rest', 60)} body={body} inert={st.view !== 'rest'}>
            <Rest st={st} on={act.history?.show} />
          </Layer>
          <Layer k={k('glance', 80)} body={body} inert={st.view !== 'glance'}>
            <div style={{ position: 'absolute', inset: 0, opacity: fresh, transform: `translateY(${(1 - fresh) * -10}px)` }}>{st.note ? <NoteGlance state={st} time={time} on={act.glance} /> : null}</div>
          </Layer>
          <Layer k={k('banner')} width={notifSpec.banner.w} body={body} inert={st.view !== 'banner'}>
            {st.note ? <Banner state={st} time={time} on={act.banner} forced={forced} /> : null}
          </Layer>
          <Layer k={k('history')} width={notifSpec.history.w} body={body} inert={st.view !== 'history'}>
            <HistoryPanel state={st} on={{ ...act.history, close: act.history?.close }} />
          </Layer>
        </Island>
        <ToastLayer st={st} time={time} top={body.h + 18} undo={act.undo} />
        <ContextMenu open={Boolean(st.menu)} x={st.menu?.x} y={st.menu?.y} bounds={st.menu?.bounds} items={noteMenu(st)} label="Notification actions" onTrigger={act.trigger} onClose={act.closeMenu} />
      </div>
    </Desk>
  );
}

const senders = [
  { id: 'ana', label: 'Ana, WhatsApp' },
  { id: 'platform', label: '#platform, Slack' },
  { id: 'long', label: 'Kenji, a long one' },
  { id: 'review', label: 'Calendar' },
];

// The story component: `script` ([{at, state}] over notifBase),
// `interactive` (with buttons that send notes), `forced`, `caption`.
export function NotifStory({ script, interactive = false, forced, height = 460, caption }) {
  const { history, time, state, send } = useHistory(script);
  const stage = useRef(null);
  const act = interactive ? notifAct(state, send, stage) : {};
  return (
    <div style={{ display: 'grid', gap: 14, justifyItems: 'center', paddingBottom: 16 }}>
      <NotifStage history={history} time={time} act={act} forced={forced} stage={stage} height={height} />
      {interactive ? (
        <div role="group" aria-label="Send a notification" style={{ display: 'flex', flexWrap: 'wrap', gap: 8, justifyContent: 'center' }}>
          {senders.map((s) => (
            <Button key={s.id} size="sm" glyph={glyphs.send} onPress={() => act.arrive(s.id)}>
              {s.label}
            </Button>
          ))}
        </div>
      ) : null}
      {caption ? <Hint>{caption}</Hint> : null}
    </div>
  );
}

// A script over notifBase: each step's `state` is a patch, or a function
// (state before, at) returning one, so arrivals can build on what is there.
export function notifScript(patch = {}, steps = []) {
  let current = { ...notifBase, ...patch };
  const out = [{ at: 0, state: current }];
  for (const step of steps) {
    const next = typeof step.state === 'function' ? step.state(current, step.at) : step.state;
    current = { ...current, ...next };
    out.push({ at: step.at, state: next });
  }
  return out;
}

export const notifStill = (patch, caption, extra = {}) => ({ args: { script: notifScript(patch), caption, ...extra } });
