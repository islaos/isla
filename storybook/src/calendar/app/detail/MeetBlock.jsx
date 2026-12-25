// The video call block in the event detail: the call's tile, its link with a copy button, and Join, which turns primary ten minutes before the start.
import { Button } from '../../../kit/buttons/Button.jsx';
import { CircleButton } from '../../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../../kit/core/glyphs.js';
import { Glyph } from '../../../pill/content/bits.jsx';

// calendar-final SPEC (Meet block): a 40 px tile radius 12, the link 12
// inkDim with copy, Join on the right. Proposed: Join is secondary until
// T-10, then primary, so the accent marks the one thing to do now.
export const meetSpec = { tile: 40, radius: 16, pad: 12 };

export function MeetBlock({ event: e, minutes, act = {} }) {
  const s = meetSpec;
  const live = e.day === 0 && e.start - minutes <= 10 && minutes < e.end;
  return (
    <div
      style={{
        display: 'flex',
        alignItems: 'center',
        gap: 12,
        padding: s.pad,
        borderRadius: s.radius,
        background: 'var(--isla-fill)',
      }}
    >
      <span
        aria-hidden="true"
        style={{
          width: s.tile,
          height: s.tile,
          borderRadius: 12,
          background: 'var(--isla-successTint)',
          display: 'grid',
          placeItems: 'center',
          flex: 'none',
        }}
      >
        <Glyph code={glyphs.video} size={20} color="var(--isla-success)" />
      </span>
      <span style={{ flex: 1, minWidth: 0, display: 'flex', flexDirection: 'column' }}>
        <span style={{ fontSize: 13, fontWeight: 700 }}>Video call</span>
        <span
          style={{
            display: 'flex',
            alignItems: 'center',
            gap: 2,
            minWidth: 0,
            fontSize: 12,
            color: 'var(--isla-inkDim)',
          }}
        >
          <span style={{ minWidth: 0, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
            {e.meet}
          </span>
          <CircleButton glyph={glyphs.copy} label="Copy link" size={24} variant="quiet" onPress={act.copy} />
        </span>
      </span>
      <span style={{ flex: 'none' }}>
        <Button variant={live ? 'primary' : 'secondary'} size="sm" glyph={glyphs.video} onPress={act.join}>
          Join
        </Button>
      </span>
    </div>
  );
}
