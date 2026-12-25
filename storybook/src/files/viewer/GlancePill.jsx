// The island at rest after a picture is saved: its thumbnail and its name, ready to grow into the Viewer.
import { Thumb } from '../parts/KindIcon.jsx';
import { glanceSpec } from '../data/files-state.js';

// Proposed (no Files glance today): a 20 thumbnail radius 6 at 6 in, the
// name 13 semibold after 8, the pill 32 high like every glance.
export function GlancePill({ item, width }) {
  const s = glanceSpec;
  return (
    <div
      style={{
        display: 'flex',
        alignItems: 'center',
        gap: s.gap,
        width,
        height: s.height,
        padding: `0 14px 0 ${s.padX}px`,
        boxSizing: 'border-box',
      }}
    >
      <Thumb item={{ ...item, duration: undefined }} width={s.thumb} height={s.thumb} radius={s.thumbRadius} />
      <span
        style={{
          fontSize: s.text,
          fontWeight: 600,
          color: 'var(--isla-ink)',
          whiteSpace: 'nowrap',
          overflow: 'hidden',
          textOverflow: 'ellipsis',
        }}
      >
        {item.name}
      </span>
    </div>
  );
}
