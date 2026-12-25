// The left rail Slack's workspaces and Discord's servers share: faces in a column, a pill on the left edge that grows from an unread dot to the selected bar in story time, and red mention badges.
import { FocusRing, StateFills, bare } from '../../../kit/core/Layers.jsx';
import { usePressable } from '../../../kit/core/use-press.js';
import { Avatar } from '../../../kit/identity/Avatar.jsx';
import { Badge } from '../../../kit/identity/Badge.jsx';
import { changesOf } from '../../../pill/motion/deck.js';
import { ease, fixedTweenAt } from '../../../pill/motion/tween.js';
import { Glyph } from '../../../pill/content/bits.jsx';

// Discord's guild pill: 4 wide, 8 for unread, 20 on hover, 40 selected,
// on 200 ms out-cubic (proposed timing); faces 48 with a 12 gap.
export const railSpec = { width: 72, face: 48, gap: 8, pill: 4, unread: 8, hover: 20, selected: 40, ms: 200 };

function Face({ item, size, shape, selected, p, onPress, onMenu }) {
  const { handlers, look } = usePressable({}, 'circle');
  const h = Math.max(item.dot ? railSpec.unread : 0, look.hover * railSpec.hover, p * railSpec.selected);
  const radius = shape === 'square' ? Math.round(size * 0.28) : size / 2 - (size / 2 - size * 0.3) * p;
  return (
    <div style={{ position: 'relative', display: 'flex', justifyContent: 'center', width: '100%' }}>
      <span
        aria-hidden="true"
        style={{
          position: 'absolute',
          left: 0,
          top: (size - h) / 2,
          width: railSpec.pill,
          height: h,
          borderRadius: '0 4px 4px 0',
          background: 'var(--isla-ink)',
          opacity: h > 0.5 ? 1 : 0,
        }}
      />
      <button
        type="button"
        aria-label={`${item.name}${item.badge ? `, ${item.badge} mentions` : item.dot ? ', unread' : ''}`}
        aria-current={selected || undefined}
        onClick={onPress}
        onContextMenu={onMenu}
        {...handlers}
        style={{
          ...bare,
          position: 'relative',
          width: size,
          height: size,
          borderRadius: radius,
          overflow: 'visible',
          transform: `scale(${look.scale})`,
          cursor: onPress ? 'pointer' : 'default',
        }}
      >
        {item.glyph ? (
          <span
            style={{
              display: 'flex',
              width: size,
              height: size,
              alignItems: 'center',
              justifyContent: 'center',
              borderRadius: radius,
              background: selected ? 'var(--isla-accent)' : 'var(--isla-fill)',
            }}
          >
            <Glyph
              code={item.glyph}
              size={Math.round(size * 0.46)}
              color={selected ? 'var(--isla-inkOnAccent)' : 'var(--isla-ink)'}
            />
          </span>
        ) : (
          <span style={{ display: 'block', borderRadius: radius, overflow: 'hidden', width: size, height: size }}>
            <Avatar name={item.name} size={size} shape="square" style={{ borderRadius: radius }} />
          </span>
        )}
        <StateFills hover={selected ? 0 : look.hover} press={look.press} radius={radius} />
        <FocusRing level={look.focus} radius={radius} />
        {item.badge ? (
          <span style={{ position: 'absolute', right: -5, bottom: -3 }}>
            <Badge count={item.badge} tone="danger" size="sm" ring="var(--isla-raised)" />
          </span>
        ) : null}
      </button>
    </div>
  );
}

// `items` [{id, name, glyph, badge, dot}] with {separator: true} between
// groups; `pick(state)` the selected id; `history`, `time`; `onPick(id)`;
// `onMenu(e, id)`; `size` and `shape` ('circle' morphs to a rounded square
// while selected, Discord; 'square' stays, Slack); `label`.
export function Rail({
  items,
  pick,
  history,
  time,
  state,
  onPick,
  onMenu,
  size = railSpec.face,
  shape = 'circle',
  label,
  footer,
}) {
  return (
    <nav
      aria-label={label}
      style={{
        height: '100%',
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center',
        gap: railSpec.gap,
        paddingTop: 10,
      }}
    >
      {items.map((item, i) => {
        if (item.separator)
          return (
            <span
              key={`sep-${i}`}
              aria-hidden="true"
              style={{ width: 32, height: 2, borderRadius: 1, background: 'var(--isla-line)', margin: '2px 0' }}
            />
          );
        const p = fixedTweenAt(
          changesOf(history, (s) => (pick(s) === item.id ? 1 : 0)),
          time,
          railSpec.ms,
          ease.outCubic,
        );
        return (
          <Face
            key={item.id}
            item={item}
            size={size}
            shape={shape}
            selected={pick(state) === item.id}
            p={p}
            onPress={onPick ? () => onPick(item.id) : undefined}
            onMenu={onMenu ? (e) => onMenu(e, item.id) : undefined}
          />
        );
      })}
      <span style={{ flex: 1 }} />
      {footer}
    </nav>
  );
}
