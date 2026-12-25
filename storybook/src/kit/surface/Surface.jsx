// The surfaces every Isla screen stacks: the sheet the island opens into, raised sections on it, and the overlay panels that float above.
import { forwardRef } from 'react';

// Each level: its token, default radius and padding, border and shadow.
// sheet: ExpandedView.qml:44 (radius 34, pad 16); raised: MediaCard.qml:345
// (radius 22); tile: HubTile.qml (radius 16); overlay: MenuPanel.qml
// (radius 14, pad 6, 1 px line, shadow 32 / 12); raisedHigh: CardToast.qml.
export const surfaceLevels = {
  sheet: { color: 'var(--isla-sheet)', radius: 34, padding: 16, shadow: '0 8px 28px var(--isla-shadow)' },
  raised: { color: 'var(--isla-raised)', radius: 22, padding: 12 },
  tile: { color: 'var(--isla-raised)', radius: 16, padding: 0 },
  raisedHigh: { color: 'var(--isla-raisedHigh)', radius: 18, padding: 12 },
  overlay: {
    color: 'var(--isla-overlay)',
    radius: 14,
    padding: 6,
    border: 'var(--isla-line)',
    shadow: '0 12px 32px var(--isla-shadow)',
  },
  input: { color: 'var(--isla-fill)', radius: 20, padding: 0 },
};

// A rounded surface at one level. `radius`, `padding`, `shadow` and
// `border` override the level's; extra props go to the element.
export const Surface = forwardRef(function Surface(
  { level = 'raised', radius, padding, shadow, border, as: Tag = 'div', style, children, ...rest },
  ref,
) {
  const l = surfaceLevels[level] ?? surfaceLevels.raised;
  const line = border ?? l.border;
  return (
    <Tag
      ref={ref}
      data-surface={level}
      style={{
        position: 'relative',
        background: l.color,
        borderRadius: radius ?? l.radius,
        padding: padding ?? l.padding,
        boxShadow:
          [shadow ?? l.shadow, line ? `inset 0 0 0 1px ${line}` : null].filter(Boolean).join(', ') || undefined,
        boxSizing: 'border-box',
        color: 'var(--isla-ink)',
        ...style,
      }}
      {...rest}
    >
      {children}
    </Tag>
  );
});

// The open island's sheet: 420 wide by default, radius 34, padding 16, the
// open shadow (IslandShadow.qml), its sections stacked 12 apart.
export function Sheet({ width = 420, gap = 12, style, children, ...rest }) {
  return (
    <Surface level="sheet" style={{ width, display: 'flex', flexDirection: 'column', gap, ...style }} {...rest}>
      {children}
    </Surface>
  );
}

// A section title on a sheet ("Notifications"): 13 bold inkDim, with an
// optional trailing slot (Notifications header in the hub, proposed).
export function SectionHead({ title, trailing, style }) {
  return (
    <div
      style={{
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'space-between',
        minHeight: 28,
        padding: '0 4px 0 6px',
        ...style,
      }}
    >
      <span style={{ fontSize: 13, fontWeight: 700, color: 'var(--isla-inkDim)' }}>{title}</span>
      {trailing ? <span style={{ display: 'flex', gap: 2 }}>{trailing}</span> : null}
    </div>
  );
}
