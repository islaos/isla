// A media list row (browse/results/ResultRow.qml): 48 tall, art or a track number, title and byline, a tabular meta; playing, hover, keyboard-selected and right click.
import { StateFills, FocusRing, bare } from '../../kit/core/Layers.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { mergeHandlers, usePressable } from '../../kit/core/use-press.js';
import { Glyph } from '../../pill/content/bits.jsx';
import { Cover } from './Cover.jsx';
import { Equalizer } from './Equalizer.jsx';

export const trackRowSpec = {
  height: 48,
  art: 32,
  artRadius: 8,
  title: 14,
  sub: 12.5,
  meta: 12,
  padX: 8,
  gap: 12,
  radius: 12,
};

function Lead({ cover, number, round, current, playing, time, hot }) {
  const s = trackRowSpec;
  if (number != null) {
    return (
      <span
        style={{
          width: s.art,
          display: 'flex',
          justifyContent: 'center',
          flex: 'none',
          fontSize: 13,
          color: current ? 'var(--isla-accent)' : 'var(--isla-inkDim)',
          fontVariantNumeric: 'tabular-nums',
        }}
      >
        {current ? (
          <Equalizer time={time} playing={playing} size={12} />
        ) : hot ? (
          <Glyph code={glyphs.play} size={16} />
        ) : (
          number
        )}
      </span>
    );
  }
  return (
    <span style={{ position: 'relative', flex: 'none' }}>
      <Cover cover={cover} size={s.art} radius={round ? s.art / 2 : s.artRadius} shade={current ? 1 : 0} />
      {current ? (
        <span
          style={{ position: 'absolute', inset: 0, display: 'flex', alignItems: 'center', justifyContent: 'center' }}
        >
          <Equalizer time={time} playing={playing} size={12} color="#fff" />
        </span>
      ) : null}
    </span>
  );
}

// `title`, `sub`, `meta`; `cover` or `number` leads; `round` art (an
// artist); `current` (the playing one) with `playing` and `time`;
// `selected` (keyboard), `forced` states; `onPress`, `onMenu(event)`.
export function TrackRow({
  title,
  sub,
  meta,
  cover,
  number,
  round,
  current = false,
  playing = false,
  time = 0,
  selected = false,
  forced,
  onPress,
  onMenu,
  trailing,
}) {
  const s = trackRowSpec;
  const { handlers, look, hovered } = usePressable({ forced }, 'row');
  const hot = hovered || selected;
  const menuHandlers = onMenu
    ? {
        onContextMenu: (e) => onMenu(e),
        onKeyDown: (e) => (e.key === 'ContextMenu' || (e.shiftKey && e.key === 'F10')) && onMenu(e),
      }
    : {};
  return (
    <button
      type="button"
      role="option"
      aria-selected={selected}
      aria-current={current ? 'true' : undefined}
      {...mergeHandlers(handlers, menuHandlers)}
      onClick={onPress}
      style={{
        ...bare,
        position: 'relative',
        width: '100%',
        height: s.height,
        display: 'flex',
        alignItems: 'center',
        gap: s.gap,
        padding: `0 ${s.padX}px`,
        borderRadius: s.radius,
        transform: `scale(${look.scale})`,
        textAlign: 'left',
      }}
    >
      {selected ? (
        <span
          aria-hidden="true"
          style={{ position: 'absolute', inset: 0, borderRadius: s.radius, background: 'var(--isla-accentTint)' }}
        />
      ) : null}
      <StateFills hover={selected ? 0 : look.hover} press={look.press} radius={s.radius} />
      <FocusRing level={look.focus} radius={s.radius} offset={-1} />
      <Lead cover={cover} number={number} round={round} current={current} playing={playing} time={time} hot={hot} />
      <span style={{ position: 'relative', flex: 1, minWidth: 0, display: 'grid', gap: 1 }}>
        <span
          style={{
            fontSize: s.title,
            lineHeight: '18px',
            color: current ? 'var(--isla-accent)' : 'var(--isla-ink)',
            whiteSpace: 'nowrap',
            overflow: 'hidden',
            textOverflow: 'ellipsis',
          }}
        >
          {title}
        </span>
        {sub ? (
          <span
            style={{
              fontSize: s.sub,
              lineHeight: '16px',
              color: 'var(--isla-inkDim)',
              whiteSpace: 'nowrap',
              overflow: 'hidden',
              textOverflow: 'ellipsis',
            }}
          >
            {sub}
          </span>
        ) : null}
      </span>
      {trailing}
      {selected ? (
        <span
          style={{
            position: 'relative',
            display: 'inline-flex',
            alignItems: 'center',
            gap: 4,
            fontSize: 11,
            color: 'var(--isla-accent)',
          }}
        >
          <Glyph code={glyphs.enter} size={13} color="var(--isla-accent)" /> Play
        </span>
      ) : meta ? (
        <span
          style={{
            position: 'relative',
            fontSize: s.meta,
            color: 'var(--isla-inkFaint)',
            fontVariantNumeric: 'tabular-nums',
          }}
        >
          {meta}
        </span>
      ) : null}
    </button>
  );
}
