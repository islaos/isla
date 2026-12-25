// Section chips (browse/SectionTabs.qml): 28 tall capsules on one line with a lit pill that springs between them (0.32 / 0.84), an optional count badge, arrow keys roving.
import { useRef } from 'react';
import { FocusRing, StateFills, bare } from '../../kit/core/Layers.jsx';
import { mergeHandlers, usePressable } from '../../kit/core/use-press.js';
import { prefersReducedMotion, useSpring } from '../../kit/core/use-track.js';
import { textWidth } from '../../pill/content/measure.js';
import { useIslaTheme } from '../../theme/IslaTheme.jsx';

export const chipSpec = {
  height: 28,
  radius: 14,
  padX: 12,
  gap: 4,
  text: 13,
  badge: 18,
  spring: { response: 0.32, dampingFraction: 0.84 },
};

function widthsOf(tabs, family) {
  return tabs.map((tab) =>
    Math.ceil(
      textWidth(tab.label, { size: chipSpec.text, weight: 500, family }) +
        2 * chipSpec.padX +
        (tab.count ? chipSpec.badge + 6 : 0),
    ),
  );
}

function Chip({ tab, lit, width, chipRef, onPress, onKeyDown }) {
  const s = chipSpec;
  const { handlers, look } = usePressable({}, 'capsule');
  return (
    <button
      ref={chipRef}
      type="button"
      role="tab"
      aria-selected={lit}
      tabIndex={lit ? 0 : -1}
      onClick={onPress}
      {...mergeHandlers(handlers, { onKeyDown })}
      style={{
        ...bare,
        position: 'relative',
        width,
        height: s.height,
        borderRadius: s.radius,
        display: 'inline-flex',
        alignItems: 'center',
        justifyContent: 'center',
        gap: 6,
        fontSize: s.text,
        fontWeight: 500,
        color: lit ? 'var(--isla-ink)' : 'var(--isla-inkDim)',
        transform: `scale(${look.scale})`,
      }}
    >
      <StateFills hover={lit ? 0 : look.hover} press={look.press} radius={s.radius} />
      <FocusRing level={look.focus} radius={s.radius} />
      <span style={{ position: 'relative' }}>{tab.label}</span>
      {tab.count ? (
        <span
          style={{
            position: 'relative',
            minWidth: s.badge,
            height: s.badge,
            padding: '0 5px',
            boxSizing: 'border-box',
            borderRadius: s.badge / 2,
            background: lit ? 'var(--isla-accent)' : 'var(--isla-fill)',
            color: lit ? 'var(--isla-inkOnAccent)' : 'var(--isla-inkDim)',
            fontSize: 11,
            fontWeight: 700,
            lineHeight: `${s.badge}px`,
            fontVariantNumeric: 'tabular-nums',
          }}
        >
          {tab.count}
        </span>
      ) : null}
    </button>
  );
}

// `tabs` [{id, label, count}]; `value` the lit id; `onChange(id)`; `label`.
export function ChipTabs({ tabs, value, onChange, label = 'Sections' }) {
  const s = chipSpec;
  const { fonts } = useIslaTheme();
  const refs = useRef([]);
  const widths = widthsOf(tabs, fonts.font);
  const lefts = widths.map((_, i) => widths.slice(0, i).reduce((a, w) => a + w + s.gap, 0));
  const index = Math.max(
    0,
    tabs.findIndex((t) => t.id === value),
  );
  const params = prefersReducedMotion() ? { response: 0.01, dampingFraction: 1 } : s.spring;
  const x = useSpring(lefts[index], params);
  const w = useSpring(widths[index], params);
  const move = (e, i) => {
    const step = { ArrowRight: 1, ArrowLeft: -1 }[e.key];
    if (!step) return;
    e.preventDefault();
    const next = (i + step + tabs.length) % tabs.length;
    refs.current[next]?.focus();
    onChange?.(tabs[next].id);
  };
  return (
    <div
      role="tablist"
      aria-label={label}
      style={{ position: 'relative', display: 'flex', gap: s.gap, height: s.height }}
    >
      <span
        aria-hidden="true"
        style={{
          position: 'absolute',
          left: 0,
          top: 0,
          width: w,
          height: s.height,
          borderRadius: s.radius,
          background: 'var(--isla-fillHover)',
          transform: `translateX(${x}px)`,
        }}
      />
      {tabs.map((tab, i) => {
        const lit = tab.id === value;
        return (
          <Chip
            key={tab.id}
            tab={tab}
            lit={lit}
            width={widths[i]}
            chipRef={(el) => (refs.current[i] = el)}
            onPress={() => onChange?.(tab.id)}
            onKeyDown={(e) => move(e, i)}
          />
        );
      })}
    </div>
  );
}
