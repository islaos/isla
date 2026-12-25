// The count badge on an app or a tab (shell/panel/hub/AppGrid.qml), a bare dot for "something new", and the bump it gives when the count rises.
import { curves, useTrack } from '../core/use-track.js';

// AppGrid.qml: 21 high, at least the text plus 12 wide, a 2 px ring of the
// surface under it, 11 bold tabular digits in the face's ink, "99+" past
// 99. dot: PanelTools.qml's 6 px accent dot. The bump (SlackChip.qml: 1,
// 1.22, 1 over 320 ms) plays when `count` rises.
export const badgeSpec = { height: 21, minPad: 12, ring: 2, font: 11, dot: 6, max: 99, bump: 1.22, bumpMs: 320 };

// md is AppGrid.qml's badge. sm (proposed) is for 32 px buttons, where a
// 21 px badge covers most of the glyph it sits on.
export const badgeSizes = { md: { height: 21, minPad: 12, font: 11 }, sm: { height: 16, minPad: 8, font: 10 } };

export const badgeTones = {
  accent: { face: 'var(--isla-accent)', ink: 'var(--isla-inkOnAccent)' },
  danger: { face: 'var(--isla-danger)', ink: 'var(--isla-inkOnDanger)' },
  neutral: { face: 'var(--isla-fillPress)', ink: 'var(--isla-ink)' },
};

// The bump: up to `bump` in the first half (OutCubic), back in the second,
// timed from the last change that raised the count.
function useBump(count) {
  const { changes, time } = useTrack(count);
  const rise = [...changes]
    .reverse()
    .find((c, i, list) => c.at <= time && i < list.length - 1 && c.target > list[i + 1].target);
  const k = rise ? (time - rise.at) / (badgeSpec.bumpMs / 1000) : 1;
  if (k >= 1) return 1;
  const up = k < 0.5 ? curves.outCubic(k * 2) : 1 - curves.outCubic((k - 0.5) * 2);
  return 1 + (badgeSpec.bump - 1) * up;
}

// `count` (hidden at 0 unless `dot`), `tone`, `size` ('md' or 'sm'), `dot`,
// `ring` (the colour under it), `label` for screen readers ("3 unread").
export function Badge({
  count = 0,
  tone = 'accent',
  size = 'md',
  dot = false,
  ring = 'var(--isla-raised)',
  label,
  style,
}) {
  const t = badgeTones[tone];
  const z = badgeSizes[size];
  const scale = useBump(count);
  if (dot) {
    return (
      <span
        role="status"
        aria-label={label ?? 'New'}
        style={{
          display: 'inline-block',
          width: badgeSpec.dot,
          height: badgeSpec.dot,
          borderRadius: '50%',
          background: t.face,
          ...style,
        }}
      />
    );
  }
  if (!count) return null;
  const text = count > badgeSpec.max ? `${badgeSpec.max}+` : String(count);
  return (
    <span
      role="status"
      aria-label={label ?? `${count} unread`}
      data-probe="badge"
      style={{
        display: 'inline-flex',
        alignItems: 'center',
        justifyContent: 'center',
        boxSizing: 'border-box',
        height: z.height,
        minWidth: z.height,
        padding: `0 ${z.minPad / 2}px`,
        borderRadius: z.height / 2,
        background: t.face,
        boxShadow: `0 0 0 ${badgeSpec.ring}px ${ring}`,
        color: t.ink,
        fontSize: z.font,
        fontWeight: 700,
        fontVariantNumeric: 'tabular-nums',
        lineHeight: 1,
        transform: `scale(${scale})`,
        ...style,
      }}
    >
      {text}
    </span>
  );
}
