// The status viewer: progress bars on top, the author, the picture with its caption, a reply field.
import { CircleButton } from '../../../kit/buttons/CircleButton.jsx';
import { Avatar } from '../../../kit/identity/Avatar.jsx';
import { Glyph } from '../../../pill/content/bits.jsx';
import { chatGlyphs as g } from '../../parts/glyphs.js';
import { Picture } from '../../parts/thread/Media.jsx';
import { line } from './Row.jsx';
import { tabSpec } from './spec.js';

// The viewer: progress bars on top (the open update fills over 5 s of
// story time), the author, the picture with its caption, a reply field.
export function StatusViewer({ state: st, time, act }) {
  const x = st.statuses.find((y) => y.id === st.watching.id);
  const played = Math.max(0, time - st.watching.at) / tabSpec.updateFor;
  const index = Math.min(x.updates.length - 1, Math.floor(played));
  const update = x.updates[index];
  return (
    <div
      role="dialog"
      aria-label={`${x.name}'s status`}
      style={{
        position: 'relative',
        height: '100%',
        borderRadius: 22,
        overflow: 'hidden',
        background: 'var(--isla-raised)',
      }}
    >
      <div style={{ position: 'absolute', inset: 0 }}>
        <Picture tone={update.tone} width="100%" height="100%" radius={0} label={update.caption} />
      </div>
      <div
        style={{
          position: 'absolute',
          inset: '0 0 auto',
          padding: '12px 14px 28px',
          background: 'linear-gradient(var(--isla-scrim), transparent)',
        }}
      >
        <div style={{ display: 'flex', gap: 4 }}>
          {x.updates.map((u, i) => (
            <span
              key={i}
              style={{ flex: 1, height: 3, borderRadius: 2, background: 'var(--isla-line)', overflow: 'hidden' }}
            >
              <span
                style={{
                  display: 'block',
                  height: '100%',
                  background: 'var(--isla-ink)',
                  transformOrigin: 'left',
                  transform: `scaleX(${Math.min(1, Math.max(0, played - i))})`,
                }}
              />
            </span>
          ))}
        </div>
        <div style={{ display: 'flex', alignItems: 'center', gap: 10, marginTop: 12 }}>
          <Avatar name={x.name} size={36} ring="transparent" />
          <span style={{ flex: 1, minWidth: 0 }}>
            <span style={{ ...line, display: 'block', fontSize: 14, fontWeight: 700, color: 'var(--isla-ink)' }}>
              {x.name}
            </span>
            <span style={{ fontSize: 12, color: 'var(--isla-inkDim)' }}>{x.time}</span>
          </span>
          <CircleButton
            glyph={g.close}
            label="Close (Esc)"
            size={34}
            variant="default"
            onPress={act.patch ? () => act.patch({ watching: null }) : undefined}
          />
        </div>
      </div>
      <div
        style={{
          position: 'absolute',
          inset: 'auto 0 0',
          display: 'grid',
          justifyItems: 'center',
          gap: 14,
          padding: '40px 18px 16px',
          background: 'linear-gradient(transparent, var(--isla-scrim))',
        }}
      >
        <span
          style={{
            maxWidth: '80%',
            padding: '6px 12px',
            borderRadius: 12,
            background: 'var(--isla-overlay)',
            fontSize: 15,
            fontWeight: 600,
            color: 'var(--isla-ink)',
            textAlign: 'center',
          }}
        >
          {update.caption}
        </span>
        <span
          style={{
            justifySelf: 'stretch',
            display: 'flex',
            alignItems: 'center',
            gap: 8,
            height: 44,
            padding: '0 6px 0 16px',
            borderRadius: 22,
            background: 'var(--isla-overlay)',
            fontSize: 14,
            color: 'var(--isla-inkFaint)',
          }}
        >
          <input
            aria-label={`Reply to ${x.name}`}
            placeholder={`Reply to ${x.name.split(' ')[0]}…`}
            style={{
              flex: 1,
              minWidth: 0,
              border: 0,
              background: 'transparent',
              font: 'inherit',
              color: 'var(--isla-ink)',
            }}
          />
          <Glyph code={g.smile} size={20} color="var(--isla-inkDim)" />
        </span>
      </div>
    </div>
  );
}
