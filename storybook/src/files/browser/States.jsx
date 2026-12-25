// What the browser body shows when there is nothing to list: a folder being read (placeholders shaped like the view), an empty folder, an empty Trash, a search with no results, and a folder that could not be read.
import { useClock } from '../../clock/clock.js';
import { glyphs } from '../../kit/core/glyphs.js';
import { prefersReducedMotion } from '../../kit/core/use-track.js';
import { EmptyState } from '../../kit/feedback/EmptyState.jsx';
import { cellOf, frame, gridSpec, listSpec } from '../data/layout.js';
import { nameOfPath } from '../data/tree.js';

// Proposed (today a blank body and "0 items"): placeholders in the
// shape of the view breathe on a 1.6 s cycle (as the kit's RowPlaceholder)
// so the folder does not jump when it lands; empty and error states sit
// a third of the way down the body, each with its one way out.
// The placeholder ink: the theme's ink at 10%, which reads on both the
// dark and the light sheet (the fill token nearly vanishes on light).
const ghost = 'color-mix(in srgb, var(--isla-ink) 10%, transparent)';

function useBreath() {
  const { time } = useClock();
  const breath = prefersReducedMotion() ? 0.5 : 0.5 + 0.5 * Math.sin((time * 2 * Math.PI) / 1.6);
  return 0.6 + 0.4 * breath;
}

function GridSkeleton() {
  const opacity = useBreath();
  return (
    <div aria-hidden="true" style={{ position: 'absolute', inset: 0, opacity }}>
      {Array.from({ length: 10 }, (_, i) => {
        const c = cellOf(i, frame.mainW);
        return (
          <span key={i}>
            <span
              style={{
                position: 'absolute',
                left: c.thumb.x,
                top: c.thumb.y,
                width: c.thumb.w,
                height: c.thumb.h,
                borderRadius: gridSpec.thumbRadius,
                background: ghost,
              }}
            />
            <span
              style={{
                position: 'absolute',
                left: c.x + c.w * 0.25,
                top: c.ring.y + c.ring.h + 10,
                width: c.w * 0.5,
                height: 8,
                borderRadius: 4,
                background: ghost,
              }}
            />
          </span>
        );
      })}
    </div>
  );
}

// Rows in the list's own columns: icon, name, size and date bars.
function ListSkeleton() {
  const s = listSpec;
  const opacity = useBreath();
  const bar = (width, extra) => <span style={{ height: 8, width, borderRadius: 4, background: ghost, ...extra }} />;
  return (
    <div aria-hidden="true" style={{ position: 'absolute', inset: 0, paddingTop: s.header + s.inset, opacity }}>
      {Array.from({ length: 9 }, (_, i) => (
        <div
          key={i}
          style={{ display: 'flex', alignItems: 'center', gap: 12, height: s.row, padding: `0 16px 0 ${s.iconX}px` }}
        >
          <span style={{ width: s.icon, height: s.icon, borderRadius: 6, background: ghost, flex: 'none' }} />
          <span style={{ flex: 1, display: 'flex' }}>{bar(`${[46, 70, 34, 58, 80, 40, 64, 52, 30][i]}%`)}</span>
          <span style={{ width: s.size, display: 'flex', justifyContent: 'flex-end', flex: 'none' }}>
            {bar(40 + (i % 2) * 12)}
          </span>
          <span style={{ width: s.date, display: 'flex', justifyContent: 'flex-end', flex: 'none' }}>{bar(72)}</span>
        </div>
      ))}
    </div>
  );
}

function Centre({ children }) {
  return (
    <div style={{ position: 'absolute', left: 0, right: 0, top: 110, display: 'flex', justifyContent: 'center' }}>
      {children}
    </div>
  );
}

// `state`, `act` ({newFolder, search, go, retry}). Null when the body
// has items to show.
export function BodyState({ state: st, count, act = {} }) {
  if (st.load === 'loading') {
    return st.mode === 'grid' ? <GridSkeleton /> : <ListSkeleton />;
  }
  if (st.load === 'error') {
    return (
      <Centre>
        <EmptyState
          tone="danger"
          glyph={0xf0a4c}
          title={`Could not open ${nameOfPath(st.path)}`}
          body="Isla is not allowed to read this folder. Its owner can change that in its Properties."
          action={{ label: 'Try again', glyph: glyphs.reload, onPress: act.retry }}
        />
      </Centre>
    );
  }
  if (count) return null;
  if (st.search) {
    return (
      <Centre>
        <EmptyState
          glyph={glyphs.search}
          title={`Nothing called “${st.search}” here`}
          body={`Searched ${nameOfPath(st.path)} and the folders in it.`}
          action={
            st.path !== '~'
              ? { label: 'Search Home', glyph: glyphs.search, onPress: () => act.go?.('~', st.search) }
              : undefined
          }
        />
      </Centre>
    );
  }
  if (st.path === 'trash')
    return (
      <Centre>
        <EmptyState
          glyph={glyphs.trash}
          title="The Trash is empty"
          body="What you delete waits here until you empty it, so it can come back."
        />
      </Centre>
    );
  return (
    <Centre>
      <EmptyState
        glyph={0xf0256}
        title="This folder is empty"
        body="Drop files here from anywhere, or make a folder to start."
        action={{ label: 'New folder', glyph: 0xf0257, onPress: act.newFolder }}
      />
    </Centre>
  );
}
