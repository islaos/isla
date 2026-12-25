// Layout helpers for the kit's gallery stories: a stage, labelled cells and a sheet backdrop, so every Kit story reads the same way.

// The story's page: centred content with room around it.
export function Stage({ children, width = 760, gap = 28, style }) {
  return (
    <div style={{ maxWidth: width, margin: '0 auto', padding: '40px 24px 56px', display: 'grid', gap, ...style }}>
      {children}
    </div>
  );
}

// A titled group of specimens: an 11 px faint caption over a wrapping row.
export function Group({ title, children, gap = 16, align = 'center', style }) {
  return (
    <section style={{ display: 'grid', gap: 12 }}>
      {title ? (
        <h3
          style={{
            margin: 0,
            fontSize: 11,
            fontWeight: 700,
            letterSpacing: 0.4,
            textTransform: 'uppercase',
            color: 'var(--isla-inkFaint)',
          }}
        >
          {title}
        </h3>
      ) : null}
      <div style={{ display: 'flex', flexWrap: 'wrap', gap, alignItems: align, ...style }}>{children}</div>
    </section>
  );
}

// One specimen with its caption under it.
export function Cell({ label, children, width }) {
  return (
    <div style={{ display: 'grid', gap: 8, justifyItems: 'center', width }}>
      <div style={{ minHeight: 40, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>{children}</div>
      <span style={{ fontSize: 11, color: 'var(--isla-inkDim)', textAlign: 'center' }}>{label}</span>
    </div>
  );
}

// The black (Dark) or white (Light) sheet the kit lives on in Isla.
export function OnSheet({ children, width, padding = 16, style }) {
  return (
    <div
      style={{
        width,
        padding,
        borderRadius: 34,
        background: 'var(--isla-sheet)',
        boxShadow: '0 8px 28px var(--isla-shadow)',
        boxSizing: 'border-box',
        ...style,
      }}
    >
      {children}
    </div>
  );
}

// A short line under a story that says what to try.
export function Hint({ children }) {
  return <p style={{ margin: 0, fontSize: 12, color: 'var(--isla-inkDim)', lineHeight: 1.5 }}>{children}</p>;
}
