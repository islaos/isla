// What floats over the calendar app: the scrim, quick add, the event form and the repeating-event scope sheet, each springing in from 0.96, and the toast with its Undo.
import { useEffect, useRef } from 'react';
import { motion } from '../../kit/core/use-track.js';
import { Toast, toastSpec } from '../../kit/feedback/Toast.jsx';
import { Scrim } from '../../kit/surface/Scrim.jsx';
import { useSpringOf } from '../../clock/history.js';
import { eventsOf } from '../data/calendar-state.js';
import { monthExtras } from '../data/events.js';
import { EventForm } from './EventForm.jsx';
import { QuickAdd } from './QuickAdd.jsx';
import { ScopeSheet } from './ScopeSheet.jsx';

// Proposed: dialogs spring in on OverlayMotion's spring (response 0.3,
// damping 0.86) from 0.96 at their top edge, and leave on the same spring;
// quick add sits 132 from the app's top (under the week's day heads and
// all day row, so the Tue 6 badge stays visible), the form and the scope
// sheet centred.
export const overlaySpec = { fromScale: 0.96, quickTop: 132, formTop: 36, scopeTop: 200 };

// The last value of `key` that was set, up to `time`: a dialog keeps its
// content while it springs away.
export function lastOf(history, time, key) {
  const seen = history.filter((h) => h.at <= time && h.state[key] != null);
  return seen[seen.length - 1]?.state[key] ?? null;
}

// Focus goes back where it was when a dialog closes (its fields and
// buttons leave the page with it), so the keys and Escape keep working on
// the app behind. `fallback` is a selector for when that element is gone.
export function useFocusReturn(open, fallback) {
  const from = useRef(null);
  useEffect(() => {
    if (open) {
      from.current = document.activeElement;
      return;
    }
    const back = from.current;
    from.current = null;
    const now = document.activeElement;
    if (!back || (now && now !== document.body && !now.closest('[role="dialog"], [role="alertdialog"]'))) return;
    (back.isConnected ? back : fallback && document.querySelector(fallback))?.focus({ preventScroll: true });
  }, [open, fallback]);
}

function Pop({ p, top, children }) {
  if (p <= 0.002) return null;
  const hidden = p < 0.5 ? true : undefined;
  const scale = overlaySpec.fromScale + (1 - overlaySpec.fromScale) * p;
  return (
    <div
      aria-hidden={hidden}
      inert={hidden}
      style={{
        position: 'absolute',
        top,
        left: 0,
        right: 0,
        display: 'flex',
        justifyContent: 'center',
        pointerEvents: 'none',
        opacity: Math.min(1, p),
        transform: `scale(${scale})`,
        transformOrigin: 'top center',
      }}
    >
      <div style={{ pointerEvents: p > 0.5 ? 'auto' : 'none' }}>{children}</div>
    </div>
  );
}

// `history`, `time`, `state` ({compose, quick, form, scope}), `act`.
export function ComposeLayer({ history, time, state: st, act = {} }) {
  const quick = useSpringOf(history, (s) => (s.compose === 'quick' ? 1 : 0), motion.overlayIn);
  const form = useSpringOf(history, (s) => (s.compose === 'form' ? 1 : 0), motion.overlayIn);
  const scope = useSpringOf(history, (s) => (s.compose === 'scope' ? 1 : 0), motion.overlayIn);
  const draft = lastOf(history, time, 'form');
  const scoped = [...eventsOf(st), ...monthExtras].find((e) => e.id === lastOf(history, time, 'scope'));
  const live = Boolean(act.cancel);
  useFocusReturn(Boolean(st.compose), '[role="tab"][aria-selected="true"]');
  return (
    <Scrim shown={Boolean(st.compose)} onPress={act.cancel} label="Close">
      <Pop p={quick} top={overlaySpec.quickTop}>
        <QuickAdd
          text={st.compose === 'quick' ? st.quick : (lastOf(history, time, 'quick') ?? '')}
          events={eventsOf(st)}
          act={act}
          autoFocus={live}
        />
      </Pop>
      {draft ? (
        <Pop p={form} top={overlaySpec.formTop}>
          <EventForm form={draft} act={act} autoFocus={live} />
        </Pop>
      ) : null}
      {scoped ? (
        <Pop p={scope} top={overlaySpec.scopeTop}>
          <ScopeSheet event={scoped} pick={st.scopePick ?? 'one'} act={act} />
        </Pop>
      ) : null}
    </Scrim>
  );
}

// The toast for `state.toast` ({text, glyph, tone, at, undo}), centred
// at `pos` ({top} or {bottom}) in its layer, shown for its dwell in story
// time.
export function clockedToast(time, st, act, pos) {
  const t = st.toast;
  if (!t) return null;
  const dwell = t.undo ? toastSpec.actionDwell : toastSpec.dwell;
  const shown = time - t.at < dwell;
  return (
    <div
      style={{
        position: 'absolute',
        left: 0,
        right: 0,
        ...pos,
        display: 'flex',
        justifyContent: 'center',
        pointerEvents: 'none',
      }}
    >
      <div style={{ pointerEvents: shown ? 'auto' : 'none' }}>
        <Toast
          key={t.at}
          shown={shown}
          appear
          text={t.text}
          glyph={t.glyph}
          tone={t.tone}
          action={t.undo ? { label: 'Undo', onPress: act.undo ?? (() => {}) } : undefined}
        />
      </div>
    </div>
  );
}
