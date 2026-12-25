// The now line: 2 px of danger across a time grid or a list with an 8 px dot at its start, the one red line on the calendar.
export const nowLineSpec = { stroke: 2, dot: 8 };

export function NowLine({ top, left = 0, right = 0, label }) {
  const { stroke, dot } = nowLineSpec;
  return (
    <div
      role={label ? 'img' : undefined}
      aria-label={label}
      aria-hidden={label ? undefined : true}
      style={{
        position: 'absolute',
        top: top - stroke / 2,
        left,
        right,
        height: stroke,
        background: 'var(--isla-danger)',
        zIndex: 2,
        pointerEvents: 'none',
      }}
    >
      <span
        style={{
          position: 'absolute',
          left: -dot / 2,
          top: stroke / 2 - dot / 2,
          width: dot,
          height: dot,
          borderRadius: dot / 2,
          background: 'var(--isla-danger)',
        }}
      />
    </div>
  );
}
