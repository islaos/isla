// The pager's rows: Home at rest (the clock, with the art and wave slots while music plays) and a notification banner, ported from shell/glances.
import spec from '../pill.spec.json';
import { Artwork, glyphs, LifeRing, Waveform } from './bits.jsx';

const text = (size, weight = 400, color = 'var(--isla-ink)') => ({
  fontSize: size,
  fontWeight: weight,
  color,
  lineHeight: 1.2,
  whiteSpace: 'nowrap',
});

// ClockText.qml: bold 14, tabular digits, ink, vertically centred.
export function ClockText({ value }) {
  return <span style={{ ...text(14, 700), fontVariantNumeric: 'tabular-nums', flex: 'none' }}>{value}</span>;
}

// MediaSlot.qml: a clipping box `width` wide, 32 tall, its content on
// the left (the art) or anchored right (the wave).
function Slot({ width, opacity, align, children }) {
  return (
    <div
      style={{
        width,
        height: 32,
        opacity,
        overflow: 'hidden',
        display: 'flex',
        alignItems: 'center',
        justifyContent: align === 'right' ? 'flex-end' : 'flex-start',
        flex: 'none',
      }}
    >
      {children}
    </div>
  );
}

// RestForm.qml (minimal, no workspace pip): padding 0 16, art slot, clock,
// wave slot. `slot` is the slots' animated {width, opacity}.
export function HomeRow({ clock, slot, time }) {
  const { paddingLeft, paddingRight } = spec.states.rest.layout;
  const { artwork } = spec.states.media.layout;
  return (
    <div data-probe="home-row" style={{ display: 'flex', alignItems: 'center', height: 32, paddingLeft, paddingRight }}>
      <Slot width={slot.width} opacity={slot.opacity}>
        <Artwork size={artwork.size} />
      </Slot>
      <ClockText value={clock} />
      <Slot width={slot.width} opacity={slot.opacity} align="right">
        <Waveform time={time} />
      </Slot>
    </div>
  );
}

const ellipsis = (max) => ({ maxWidth: max, overflow: 'hidden', textOverflow: 'ellipsis' });

// NotificationRow.qml (notice scale 1): x 10, the 36 face (bell fallback,
// no picture), the text column, "now" and the life ring, 12 apart; 16 on
// the right. `remaining` is the dwell left, 1 to 0.
export function NotificationRow({ summary, app, body, remaining }) {
  const n = spec.states.notification.layout;
  return (
    <div
      data-probe="notification-row"
      style={{
        display: 'flex',
        alignItems: 'center',
        gap: n.gap,
        height: 56,
        paddingLeft: n.paddingLeft,
        paddingRight: n.paddingRight,
      }}
    >
      <Artwork size={n.face} fallback={glyphs.bell} />
      <div style={{ display: 'flex', flexDirection: 'column', gap: n.columnSpacing, flex: 'none' }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: n.app.gap }}>
          <span style={{ ...text(14, 700), ...ellipsis(n.textMax) }}>{summary}</span>
          {app ? <span style={text(11, 400, 'var(--isla-inkFaint)')}>{app}</span> : null}
        </div>
        <span style={{ ...text(12, 400, 'var(--isla-inkDim)'), ...ellipsis(n.textMax) }}>{body}</span>
      </div>
      <span style={{ ...text(12, 400, 'var(--isla-inkFaint)'), paddingLeft: n.now.leftPadding, flex: 'none' }}>
        now
      </span>
      <LifeRing size={n.lifeRing.size} stroke={n.lifeRing.stroke} value={remaining} />
    </div>
  );
}
