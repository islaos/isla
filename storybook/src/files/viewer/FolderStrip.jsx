// The docked strip under the Viewer: every picture and video in the folder as a thumbnail, the current one ringed in the accent and kept in view.
import { Glyph } from '../../pill/content/bits.jsx';
import { Thumb } from '../parts/KindIcon.jsx';

// ViewerFrame.qml strip: thumbs 96 x 64 radius 14, gap 8; the current
// ringed 2 px in the accent 4 out (radius 18); docked 80 high, radius 22.
// Proposed: the row slides to keep the current thumb centred, and a
// video's thumb carries a small play mark.
export const stripSpec = {
  height: 80,
  radius: 22,
  thumbW: 96,
  thumbH: 64,
  thumbR: 14,
  gap: 8,
  ring: 2,
  ringOut: 4,
  ringR: 18,
  pad: 12,
};

// Where the row sits in a strip `width` wide with `current` at `index`.
function offsetOf(count, index, width) {
  const s = stripSpec;
  const total = count * s.thumbW + (count - 1) * s.gap;
  if (total + s.pad * 2 <= width) return (width - total) / 2;
  const want = width / 2 - (index * (s.thumbW + s.gap) + s.thumbW / 2);
  return Math.max(width - s.pad - total, Math.min(s.pad, want));
}

// `list` the folder's media, `current` the open id, `width`, `act` ({show}).
export function FolderStrip({ list, current, width, act = {} }) {
  const s = stripSpec;
  const index = Math.max(
    0,
    list.findIndex((i) => i.id === current),
  );
  const x = offsetOf(list.length, index, width);
  return (
    <div
      role="listbox"
      aria-label="In this folder"
      aria-orientation="horizontal"
      style={{
        position: 'absolute',
        inset: 0,
        borderRadius: s.radius,
        background: 'var(--isla-raised)',
        overflow: 'hidden',
      }}
    >
      <div
        style={{
          position: 'absolute',
          top: (s.height - s.thumbH) / 2,
          left: 0,
          display: 'flex',
          gap: s.gap,
          transform: `translateX(${x}px)`,
        }}
      >
        {list.map((item) => {
          const on = item.id === current;
          return (
            <button
              key={item.id}
              type="button"
              role="option"
              aria-selected={on}
              aria-label={item.name}
              tabIndex={on ? 0 : -1}
              onClick={() => act.show?.(item.id)}
              style={{
                position: 'relative',
                width: s.thumbW,
                height: s.thumbH,
                padding: 0,
                border: 'none',
                background: 'none',
                borderRadius: s.thumbR,
                cursor: 'pointer',
                flex: 'none',
                outlineOffset: 6,
              }}
            >
              <span style={{ display: 'block', borderRadius: s.thumbR, overflow: 'hidden', opacity: on ? 1 : 0.78 }}>
                <Thumb item={{ ...item, duration: undefined }} width={s.thumbW} height={s.thumbH} radius={s.thumbR} />
              </span>
              {item.kind === 'video' ? (
                <span
                  aria-hidden="true"
                  style={{
                    position: 'absolute',
                    left: 6,
                    bottom: 6,
                    display: 'grid',
                    placeItems: 'center',
                    width: 20,
                    height: 20,
                    borderRadius: '50%',
                    background: 'var(--isla-overlay)',
                  }}
                >
                  <Glyph code={0xf040a} size={12} color="var(--isla-ink)" />
                </span>
              ) : null}
              {on ? (
                <span
                  aria-hidden="true"
                  style={{
                    position: 'absolute',
                    inset: -s.ringOut,
                    borderRadius: s.ringR,
                    boxShadow: `inset 0 0 0 ${s.ring}px var(--isla-accent)`,
                  }}
                />
              ) : null}
            </button>
          );
        })}
      </div>
    </div>
  );
}
