// The hub's glance tiles (shell/panel/hub/HubGrid.qml and HubTile.qml): three columns of 48 px raised tiles, a name over a value, and a "+N" tile when they overflow two rows.
import { avatarTones } from '../../../kit/identity/Avatar.jsx';
import { FocusRing, StateFills, bare } from '../../../kit/core/Layers.jsx';
import { usePressable } from '../../../kit/core/use-press.js';
import { Glyph } from '../../../pill/content/bits.jsx';
import { glanceGeometry, hubSpec } from '../hub-layout.js';

const t = hubSpec.tile;

// HubTile.qml:33-92: radius 16 on raised, hover and press fills over it
// (140 ms), the name 11 inkDim at (12, 7) and the value 13 bold under it;
// a small glyph in the glance's tone leads the value (proposed, the shell
// draws each glance's own mini there). Press: the kit's tile scale 0.97.
export function HubTile({ glance, width, focused, onOpen, onMenu, more, ...rest }) {
  const { handlers, look } = usePressable({ forced: focused ? { focus: true } : undefined }, 'tile');
  const tone = avatarTones[(glance?.tone ?? 0) % avatarTones.length];
  return (
    <button
      type="button"
      aria-label={more ? `${more} more glances` : `${glance.title}, ${glance.detail}, open`}
      onClick={onOpen}
      onContextMenu={onMenu}
      {...handlers}
      {...rest}
      style={{
        ...bare,
        position: 'relative',
        width,
        height: t.height,
        borderRadius: t.radius,
        background: 'var(--isla-raised)',
        transform: `scale(${look.scale})`,
        cursor: 'pointer',
        textAlign: 'left',
      }}
    >
      <StateFills hover={look.hover} press={look.press} radius={t.radius} />
      {more ? (
        <span
          style={{
            position: 'absolute',
            inset: 0,
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            fontSize: 13,
            fontWeight: 700,
            color: 'var(--isla-inkDim)',
            fontVariantNumeric: 'tabular-nums',
          }}
        >
          +{more}
        </span>
      ) : (
        <>
          <span
            style={{
              position: 'absolute',
              left: 12,
              right: 10,
              top: 7,
              fontSize: 11,
              lineHeight: '13px',
              color: 'var(--isla-inkDim)',
              whiteSpace: 'nowrap',
              overflow: 'hidden',
              textOverflow: 'ellipsis',
            }}
          >
            {glance.title}
          </span>
          <span
            style={{
              position: 'absolute',
              left: 12,
              right: 10,
              top: 22,
              display: 'flex',
              alignItems: 'center',
              gap: 5,
              fontSize: 13,
              fontWeight: 700,
              lineHeight: '18px',
              whiteSpace: 'nowrap',
              overflow: 'hidden',
            }}
          >
            <Glyph code={glance.glyph} size={13} color={tone.ink} />
            <span style={{ overflow: 'hidden', textOverflow: 'ellipsis' }}>{glance.detail}</span>
          </span>
        </>
      )}
      <FocusRing level={look.focus} radius={t.radius} />
    </button>
  );
}

// `glances`, `width` (the section's), `focusIndex`, `onOpen(glance)`,
// `onMenu(event, glance)`, `item(i)` (roving focus props for tile i).
export function GlanceTiles({ glances, width, onOpen, onMenu, item = () => ({}) }) {
  const g = glanceGeometry(glances.length);
  const w = (width - (t.cols - 1) * t.gap) / t.cols;
  const tiles = glances.slice(0, g.shown);
  return (
    <div
      role="group"
      aria-label="Glances"
      style={{ display: 'grid', gridTemplateColumns: `repeat(${t.cols}, ${w}px)`, gap: t.gap }}
    >
      {tiles.map((glance, i) => (
        <HubTile
          key={glance.id}
          glance={glance}
          width={w}
          onOpen={() => onOpen?.(glance)}
          onMenu={(e) => onMenu?.(e, glance)}
          {...item(i)}
        />
      ))}
      {g.more ? <HubTile more={g.more} width={w} onOpen={() => onOpen?.(null)} {...item(tiles.length)} /> : null}
    </div>
  );
}
