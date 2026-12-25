// A Control center quick toggle tile: the glyph, the title over its state, a click that flips it and a chevron that opens its page, each with its own press.
import { FocusRing, StateFills, bare } from '../../kit/core/Layers.jsx';
import { mergeHandlers, usePressable } from '../../kit/core/use-press.js';
import { useTween } from '../../kit/core/use-track.js';
import { Glyph } from '../../pill/content/bits.jsx';
import { g } from './glyphs-extra.js';

// Tile.qml: 88 high, radius 22, `raised`; glyph 20 at (16, 16); title
// 13 bold and state 12 at y 36, 4 apart; the chevron area 32 wide with
// chevronRight 16. On: the accent face, inkOnAccent, its state at 72%.
// Proposed: a 1 px divider between the two targets (today they read as
// one), the chevron area lit to the tile's full height, and the face
// fading 160 ms between off and on.
export const tileSpec = {
  height: 88,
  radius: 22,
  glyph: 20,
  pad: 16,
  titleY: 36,
  title: 13,
  state: 12,
  chevron: 28,
  chevronGlyph: 16,
  faceMs: 160,
};

function face(on) {
  return on ? 'var(--isla-accent)' : 'var(--isla-raised)';
}

function Words({ title, state, on }) {
  const ink = on ? 'var(--isla-inkOnAccent)' : 'var(--isla-ink)';
  return (
    <span
      style={{
        position: 'absolute',
        left: tileSpec.pad,
        right: 4,
        top: tileSpec.titleY,
        display: 'grid',
        gap: 4,
        textAlign: 'left',
      }}
    >
      <span
        style={{
          fontSize: tileSpec.title,
          fontWeight: 700,
          color: ink,
          whiteSpace: 'nowrap',
          overflow: 'hidden',
          textOverflow: 'ellipsis',
        }}
      >
        {title}
      </span>
      <span
        style={{
          fontSize: tileSpec.state,
          color: ink,
          opacity: on ? 'var(--isla-subOn)' : 'var(--isla-subOff)',
          whiteSpace: 'nowrap',
          overflow: 'hidden',
          textOverflow: 'ellipsis',
        }}
      >
        {state}
      </span>
    </span>
  );
}

function Chevron({ tile, on, forced, onDetail, keys }) {
  const { handlers, look } = usePressable({ forced: forced?.chevron }, 'circle');
  const ink = on ? 'var(--isla-inkOnAccent)' : 'var(--isla-inkFaint)';
  const lit = on ? 'color-mix(in srgb, var(--isla-inkOnAccent) 14%, transparent)' : 'var(--isla-fillHover)';
  return (
    <button
      type="button"
      aria-label={tile.detailLabel}
      onClick={onDetail}
      {...mergeHandlers(handlers, keys)}
      style={{
        ...bare,
        position: 'relative',
        width: tileSpec.chevron,
        alignSelf: 'stretch',
        cursor: 'pointer',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
      }}
    >
      <span
        aria-hidden="true"
        style={{
          position: 'absolute',
          left: 0,
          top: 14,
          bottom: 14,
          width: 1,
          background: on ? 'color-mix(in srgb, var(--isla-inkOnAccent) 22%, transparent)' : 'var(--isla-line)',
        }}
      />
      <span
        style={{
          position: 'absolute',
          inset: 4,
          borderRadius: 16,
          overflow: 'hidden',
          transform: `scale(${look.scale})`,
        }}
      >
        <StateFills hover={look.hover} press={look.press} radius={16} hoverColor={lit} />
      </span>
      <Glyph code={g.chevronRight} size={tileSpec.chevronGlyph} color={ink} style={{ position: 'relative' }} />
      <FocusRing level={look.focus} radius={16} offset={-2} />
    </button>
  );
}

// `tile` ({key, title, glyph, state, on, available, detailLabel}),
// `onToggle`, `onDetail`, `onMenu(event)` (right click), `keys` (the
// grid's roving tabIndex and arrows for each target), `forced` ({main,
// chevron} states for the gallery).
export function ControlTile({ tile, onToggle, onDetail, onMenu, keys = {}, forced }) {
  const { handlers, look } = usePressable({ disabled: tile.available === false, forced: forced?.main }, 'tile');
  const on = useTween(Boolean(tile.on), tileSpec.faceMs);
  const lit = tile.on;
  const ink = lit ? 'var(--isla-inkOnAccent)' : 'var(--isla-ink)';
  return (
    <div
      onContextMenu={onMenu}
      style={{
        position: 'relative',
        height: tileSpec.height,
        borderRadius: tileSpec.radius,
        display: 'flex',
        transform: `scale(${look.scale})`,
        opacity: tile.available === false ? 0.34 : 1,
        isolation: 'isolate',
      }}
    >
      <span
        aria-hidden="true"
        style={{ position: 'absolute', inset: 0, borderRadius: tileSpec.radius, background: face(false), zIndex: -1 }}
      />
      <span
        aria-hidden="true"
        style={{
          position: 'absolute',
          inset: 0,
          borderRadius: tileSpec.radius,
          background: face(true),
          opacity: on,
          zIndex: -1,
        }}
      />
      <button
        type="button"
        role="switch"
        aria-checked={lit}
        aria-label={`${tile.title}, ${tile.state}`}
        disabled={tile.available === false}
        onClick={onToggle}
        {...mergeHandlers(handlers, keys.main)}
        style={{
          ...bare,
          position: 'relative',
          flex: 1,
          minWidth: 0,
          cursor: 'pointer',
          borderRadius: `${tileSpec.radius}px 0 0 ${tileSpec.radius}px`,
        }}
      >
        <StateFills
          hover={lit ? 0 : look.hover}
          press={look.press}
          radius={`${tileSpec.radius}px 0 0 ${tileSpec.radius}px`}
        />
        <Glyph
          code={tile.glyph}
          size={tileSpec.glyph}
          color={ink}
          style={{ position: 'absolute', left: tileSpec.pad, top: tileSpec.pad }}
        />
        <Words title={tile.title} state={tile.state} on={lit} />
        <FocusRing level={look.focus} radius={tileSpec.radius} />
      </button>
      {onDetail ? <Chevron tile={tile} on={lit} forced={forced} onDetail={onDetail} keys={keys.chevron} /> : null}
    </div>
  );
}
