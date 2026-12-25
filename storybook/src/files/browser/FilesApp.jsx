// The Files app the island opens into: the sidebar, the toolbar, the grid or list crossfaded by mode (or a state, or a Drive panel), the rubber band and the drag proxy, the status line, and the sheets and toast over it.
import { useRef, useState } from 'react';
import { changesOf } from '../../pill/motion/deck.js';
import { revealAt } from '../../pill/motion/tween.js';
import { Section } from '../../shell/hub/parts/Section.jsx';
import { clockedToast } from '../../calendar/compose/Overlays.jsx';
import { shownOf } from '../data/files-state.js';
import { appBox, frame } from '../data/layout.js';
import { DrivePanel } from '../sheets/DrivePanel.jsx';
import { SheetLayer } from '../sheets/SheetLayer.jsx';
import { DragProxy, RubberBand } from './DragLayer.jsx';
import { FileGrid } from './FileGrid.jsx';
import { FileList } from './FileList.jsx';
import { Sidebar } from './Sidebar.jsx';
import { BodyState } from './States.jsx';
import { StatusLine } from './StatusLine.jsx';
import { Toolbar } from './Toolbar.jsx';

// Proposed: the views crossfade in 200 ms with a 6 px rise (today they
// swap); the sections reveal 60 / 120 / 170 / 220 ms after the island
// opens (DeskFrame.qml:18-21 reveals the frame at 60 from 0.97).
const modeMotion = { in: 200, out: 120, rise: 6 };

function ModeLayer({ history, time, mode, children }) {
  const p = revealAt(
    changesOf(history, (s) => s.mode === mode),
    time,
    { inDuration: modeMotion.in, outDuration: modeMotion.out },
  );
  if (p <= 0.001) return null;
  const hidden = p < 0.5 ? true : undefined;
  return (
    <div
      aria-hidden={hidden}
      inert={hidden}
      style={{ position: 'absolute', inset: 0, opacity: p, transform: `translateY(${(1 - p) * modeMotion.rise}px)` }}
    >
      {children}
    </div>
  );
}

// A drag the pointer drives (Interactive): it starts 8 px from the press
// (RubberBand.qml's threshold) and drops on whatever carries data-drop.
function useLiveDrag(app, st, act) {
  const [live, setLive] = useState(null);
  if (!act.drop) return { live: null, dragStart: undefined };
  const dragStart = (e, id) => {
    if (e.button !== 0 || st.renaming) return;
    const ids = st.selected.includes(id) ? st.selected : [id];
    const box = app.current.getBoundingClientRect();
    const sx = e.clientX;
    const sy = e.clientY;
    let last = null;
    const move = (m) => {
      if (!last && Math.hypot(m.clientX - sx, m.clientY - sy) < 8) return;
      const hit = document.elementFromPoint(m.clientX, m.clientY)?.closest('[data-drop]');
      const over = hit && !ids.includes(hit.dataset.item) ? hit : null;
      last = {
        ids,
        x: m.clientX - box.left,
        y: m.clientY - box.top,
        over: over?.dataset.item ?? over?.dataset.place,
        overPath: over?.dataset.drop,
      };
      setLive(last);
    };
    const up = () => {
      window.removeEventListener('pointermove', move);
      window.removeEventListener('pointerup', up);
      setLive(null);
      if (last?.overPath) act.drop(ids, last.overPath);
    };
    window.addEventListener('pointermove', move);
    window.addEventListener('pointerup', up);
  };
  return { live, dragStart };
}

function Body({ history, time, state: st, act, items }) {
  const h = frame.bodyH;
  if (st.path === 'drive' && st.drive !== 'ready') return <DrivePanel state={st} act={act} />;
  return (
    <div
      onContextMenu={act.backgroundMenu}
      onPointerDown={(e) => e.target === e.currentTarget && act.clear?.()}
      style={{ position: 'absolute', inset: 0 }}
    >
      <ModeLayer history={history} time={time} mode="grid">
        <FileGrid items={items} state={st} act={act} height={h} />
      </ModeLayer>
      <ModeLayer history={history} time={time} mode="list">
        <FileList items={items} state={st} act={act} height={h} />
      </ModeLayer>
      <BodyState state={st} count={items.length} act={act} />
      <RubberBand history={history} time={time} />
    </div>
  );
}

// `history`, `time`, `state`, `width` (the island body's), `act`.
export function FilesApp({ history, time, state: st, width, act = {} }) {
  const F = frame;
  const app = useRef(null);
  const { live, dragStart } = useLiveDrag(app, st, act);
  const acts = dragStart ? { ...act, dragStart } : act;
  const open = changesOf(history, (s) => s.view === 'files');
  const items = shownOf(st);
  const main = (delay, y, height, label, children, origin = 'top') => (
    <Section
      changes={open}
      time={time}
      delay={delay}
      x={F.mainX}
      y={y}
      width={F.mainW}
      height={height}
      origin={origin}
      fromScale={origin === 'top' ? 0.98 : 1}
      label={label}
    >
      {children}
    </Section>
  );
  return (
    <div
      ref={app}
      style={{
        position: 'absolute',
        top: 0,
        left: (width - appBox.width) / 2,
        width: appBox.width,
        height: appBox.height,
      }}
    >
      <Section
        changes={open}
        time={time}
        delay={F.delays.sidebar}
        x={F.inset}
        y={F.inset}
        width={F.sidebar}
        height={appBox.height - F.inset * 2}
        origin="left"
        fromScale={0.97}
      >
        <div inert={st.sheet ? true : undefined} style={{ position: 'absolute', inset: 0 }}>
          <Sidebar state={{ ...st, drag: live ?? st.drag }} act={acts} />
        </div>
      </Section>
      {main(
        F.delays.toolbar,
        F.toolbarY,
        F.toolbar,
        undefined,
        <Toolbar state={{ ...st, drag: live ?? st.drag }} count={items.length} act={acts} />,
      )}
      {main(
        F.delays.body,
        F.bodyY,
        F.bodyH,
        'Files',
        <Body history={history} time={time} state={{ ...st, drag: live ?? st.drag }} act={acts} items={items} />,
      )}
      {main(F.delays.status, F.statusY, F.status, undefined, <StatusLine state={st} items={items} />, 'bottom')}
      <DragProxy state={st} live={live} />
      {clockedToast(time, st, act, { bottom: 48 })}
      <SheetLayer history={history} time={time} state={st} act={act} />
    </div>
  );
}
