// The path bar: one crumb per folder from Home, the current one bold on the hover fill, a crumb lit in the accent while something is dragged over it, and the middle folded into one crumb when the path is too long.
import { glyphs } from '../../kit/core/glyphs.js';
import { useIslaTheme } from '../../theme/IslaTheme.jsx';
import { Glyph } from '../../pill/content/bits.jsx';
import { Press } from '../../calendar/parts/Press.jsx';
import { textWidth } from '../../calendar/parts/measure.js';
import { crumbsOf } from '../data/tree.js';

// PathBar.qml:124-166: crumbs 30 high, radius 15, padding 0 12, 14 px; a
// 14 px chevron between them; the last bold on fillHover. Proposed: when
// the crumbs overflow, the middle folds into one crumb that goes up a
// level (today they scroll sideways).
export const pathSpec = { height: 30, radius: 15, padX: 12, text: 14, chevron: 14, gap: 2 };

function fit(crumbs, width, family) {
  const s = pathSpec;
  const w = (c, last) => textWidth(c.label, s.text, last ? 700 : 400, family) + s.padX * 2 + s.chevron + s.gap * 2;
  const total = crumbs.reduce((sum, c, i) => sum + w(c, i === crumbs.length - 1), 0);
  if (total <= width || crumbs.length <= 3) return crumbs;
  return [crumbs[0], { label: '…', path: crumbs.at(-3).path, folded: true }, ...crumbs.slice(-2)];
}

function Crumb({ crumb, last, drop, onPress }) {
  const s = pathSpec;
  const face = drop ? 'var(--isla-accent)' : last ? 'var(--isla-fillHover)' : 'transparent';
  return (
    <Press
      kind="capsule"
      radius={s.radius}
      face={face}
      onPress={onPress}
      data-drop={crumb.path}
      aria-current={last ? 'location' : undefined}
      aria-label={crumb.folded ? 'Up to the folders before' : crumb.label}
      style={{ width: 'auto', flex: 'none', height: s.height, minWidth: 0, maxWidth: 220 }}
    >
      <span
        style={{
          display: 'block',
          padding: `0 ${s.padX}px`,
          lineHeight: `${s.height}px`,
          fontSize: s.text,
          fontWeight: last ? 700 : 400,
          color: drop ? 'var(--isla-inkOnAccent)' : last ? 'var(--isla-ink)' : 'var(--isla-inkDim)',
          whiteSpace: 'nowrap',
          overflow: 'hidden',
          textOverflow: 'ellipsis',
        }}
      >
        {crumb.label}
      </span>
    </Press>
  );
}

// `path`, `width`, `search` (the words, which turn the bar into a
// "Results in" line), `drop` (a crumb's path under a drag), `onGo(path)`.
export function PathBar({ path, width, search, drop, onGo }) {
  const { fonts } = useIslaTheme();
  const crumbs = fit(crumbsOf(path), width, fonts.font);
  return (
    <nav
      aria-label="Path"
      style={{
        display: 'flex',
        alignItems: 'center',
        gap: pathSpec.gap,
        width,
        minWidth: 0,
        height: 34,
        overflow: 'hidden',
      }}
    >
      {crumbs.map((c, i) => {
        const last = i === crumbs.length - 1 && !search;
        return (
          <span key={c.path + c.label} style={{ display: 'contents' }}>
            {i ? <Glyph code={glyphs.chevronRight} size={pathSpec.chevron} color="var(--isla-inkFaint)" /> : null}
            <Crumb crumb={c} last={last} drop={drop === c.path} onPress={() => onGo?.(c.path)} />
          </span>
        );
      })}
      {search ? (
        <>
          <Glyph code={glyphs.chevronRight} size={pathSpec.chevron} color="var(--isla-inkFaint)" />
          <span
            style={{
              padding: `0 ${pathSpec.padX}px`,
              lineHeight: '30px',
              borderRadius: 15,
              background: 'var(--isla-fillHover)',
              fontSize: pathSpec.text,
              fontWeight: 700,
              whiteSpace: 'nowrap',
            }}
          >
            Results
          </span>
        </>
      ) : null}
    </nav>
  );
}
