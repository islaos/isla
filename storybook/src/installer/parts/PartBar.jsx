// The disk as a bar: one segment per partition in proportion to its size, islaOS in the accent, the boot partition in success, free space as an outline.
export const roleColor = (p) =>
  p.mount === '/' || p.role === 'os'
    ? 'var(--isla-accent)'
    : p.mount === '/boot'
      ? 'var(--isla-success)'
      : 'color-mix(in srgb, var(--isla-ink) 24%, transparent)';

// `segments`: [{id, name, size, mount, role, free}] and the `total` GB they sit in.
export function PartBar({ segments, total, selected, label, height = 28 }) {
  return (
    <div
      role="img"
      aria-label={label}
      style={{
        display: 'flex',
        gap: 3,
        height,
        padding: 3,
        borderRadius: height / 2 + 3,
        background: 'var(--isla-fill)',
      }}
    >
      {segments.map((s) => (
        <span
          key={s.id}
          title={`${s.name}, ${s.size} GB`}
          style={{
            flex: `${Math.max(s.size / total, 0.012)} 1 0`,
            minWidth: 6,
            borderRadius: height / 2 - 3,
            background: s.free ? 'transparent' : roleColor(s),
            boxShadow: s.free
              ? 'inset 0 0 0 1.5px var(--isla-line)'
              : s.id === selected
                ? '0 0 0 2px var(--isla-ink)'
                : undefined,
          }}
        />
      ))}
    </div>
  );
}

export function Legend({ segments }) {
  return (
    <ul
      style={{
        display: 'flex',
        flexWrap: 'wrap',
        gap: '4px 16px',
        margin: '10px 0 0',
        padding: 0,
        listStyle: 'none',
        fontSize: 12,
        color: 'var(--isla-inkDim)',
      }}
    >
      {segments
        .filter((s) => s.size >= 0.1)
        .map((s) => (
          <li key={s.id} style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
            <span
              aria-hidden="true"
              style={{
                width: 8,
                height: 8,
                borderRadius: 4,
                background: s.free ? 'transparent' : roleColor(s),
                boxShadow: s.free ? 'inset 0 0 0 1.5px var(--isla-inkFaint)' : undefined,
              }}
            />
            {s.name}, {s.size} GB
          </li>
        ))}
    </ul>
  );
}
