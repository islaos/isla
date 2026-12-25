// What floats over the Files app behind a scrim: Properties and the delete-forever and empty-Trash questions, each springing in from 0.96 and keeping its content while it leaves.
import { motion } from '../../kit/core/use-track.js';
import { Scrim } from '../../kit/surface/Scrim.jsx';
import { useSpringOf } from '../../clock/history.js';
import { lastOf, useFocusReturn } from '../../calendar/compose/Overlays.jsx';
import { itemOf } from '../data/files-state.js';
import { frame } from '../data/layout.js';
import { nameOfPath } from '../data/tree.js';
import { ForeverSheet } from './Dialogs.jsx';
import { InfoSheet } from './InfoSheet.jsx';

// Proposed: OverlayMotion's spring (0.3 / 0.86) from 0.96 at the top
// edge, 120 from the app's top, as the calendar's dialogs. They centre on
// the content pane (right of the sidebar): the scrim covers only that pane,
// so the sidebar stays lit and the dialog sits over what it affects.
export const sheetMotion = { fromScale: 0.96, top: 120 };

function Pop({ p, children }) {
  if (p <= 0.002) return null;
  const hidden = p < 0.5 ? true : undefined;
  const scale = sheetMotion.fromScale + (1 - sheetMotion.fromScale) * p;
  return (
    <div
      aria-hidden={hidden}
      inert={hidden}
      style={{
        position: 'absolute',
        top: sheetMotion.top,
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

// `history`, `time`, `state` ({sheet, path}), `act`.
export function SheetLayer({ history, time, state: st, act = {} }) {
  const info = useSpringOf(history, (s) => (s.sheet?.kind === 'info' ? 1 : 0), motion.overlayIn);
  const ask = useSpringOf(history, (s) => (s.sheet && s.sheet.kind !== 'info' ? 1 : 0), motion.overlayIn);
  const sheet = lastOf(history, time, 'sheet');
  const item = sheet?.kind === 'info' ? itemOf(st, sheet.id) : null;
  useFocusReturn(Boolean(st.sheet), '[data-item][tabindex="0"]');
  const side = frame.inset + frame.sidebar;
  return (
    <>
      {st.sheet ? (
        <div
          aria-hidden="true"
          onClick={act.closeSheet}
          style={{ position: 'absolute', top: 0, bottom: 0, left: 0, width: side }}
        />
      ) : null}
      <div style={{ position: 'absolute', top: 0, bottom: 0, right: 0, left: side, pointerEvents: 'none' }}>
        <Scrim shown={Boolean(st.sheet)} onPress={act.closeSheet} label="Close">
          {item ? (
            <Pop p={info}>
              <InfoSheet item={item} where={nameOfPath(st.path)} state={st} act={act} />
            </Pop>
          ) : null}
          {sheet && sheet.kind !== 'info' ? (
            <Pop p={ask}>
              <ForeverSheet sheet={sheet} names={(sheet.ids ?? []).map((id) => itemOf(st, id)?.name)} act={act} />
            </Pop>
          ) : null}
        </Scrim>
      </div>
    </>
  );
}
