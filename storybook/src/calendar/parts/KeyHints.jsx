// Key hints for a status line: each key as a small keycap on the fill and what it does beside it, so a shortcut is seen before it is needed.
// Proposed (the calendar-final and files-drive mocks): keycaps 18 high,
// radius 5, padding 0 5, 10 bold tabular inkDim on `fill`; the words 11
// inkFaint, 6 from the cap; groups 14 apart.
export const keyHintSpec = { height: 18, radius: 5, padX: 5, key: 10, text: 11, gap: 6, groupGap: 14 };

export function KeyCap({ children }) {
  const s = keyHintSpec;
  return (
    <kbd
      style={{
        display: 'inline-grid',
        placeItems: 'center',
        minWidth: s.height,
        height: s.height,
        boxSizing: 'border-box',
        padding: `0 ${s.padX}px`,
        borderRadius: s.radius,
        background: 'var(--isla-fill)',
        color: 'var(--isla-inkDim)',
        fontFamily: 'inherit',
        fontSize: s.key,
        fontWeight: 700,
        fontVariantNumeric: 'tabular-nums',
      }}
    >
      {children}
    </kbd>
  );
}

// `hints`: [[keys (a string or an array), what]].
export function KeyHints({ hints, style }) {
  const s = keyHintSpec;
  return (
    <div
      style={{
        display: 'flex',
        alignItems: 'center',
        gap: s.groupGap,
        fontSize: s.text,
        color: 'var(--isla-inkFaint)',
        whiteSpace: 'nowrap',
        ...style,
      }}
    >
      {hints.map(([keys, what]) => (
        <span key={what} style={{ display: 'inline-flex', alignItems: 'center', gap: s.gap }}>
          <span style={{ display: 'inline-flex', gap: 3 }}>
            {[].concat(keys).map((k) => (
              <KeyCap key={k}>{k}</KeyCap>
            ))}
          </span>
          {what}
        </span>
      ))}
    </div>
  );
}
