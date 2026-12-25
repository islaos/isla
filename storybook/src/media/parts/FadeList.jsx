// A scrolling pane whose edges fade (18 px) only where more content waits past them, so a list never ends in a hard cut and never fades when it fits.
import { useLayoutEffect, useRef, useState } from 'react';

export const fadeSpec = { edge: 18 };

// `height` of the pane; `label` and `role` for the list it holds;
// `onKeyDown` for its keyboard model; `fade` overrides the edge size.
export function FadeList({ height, label, role = 'listbox', onKeyDown, fade = fadeSpec.edge, children, style }) {
  const pane = useRef(null);
  const [edges, setEdges] = useState({ top: false, bottom: false });
  const measure = () => {
    const el = pane.current;
    if (!el) return;
    const next = { top: el.scrollTop > 1, bottom: el.scrollTop + el.clientHeight < el.scrollHeight - 1 };
    setEdges((e) => (e.top === next.top && e.bottom === next.bottom ? e : next));
  };
  useLayoutEffect(measure);
  const mask = `linear-gradient(to bottom, ${edges.top ? 'transparent' : '#000'} 0, #000 ${fade}px, #000 calc(100% - ${fade}px), ${edges.bottom ? 'transparent' : '#000'} 100%)`;
  return (
    <div
      ref={pane}
      role={role}
      aria-label={label}
      tabIndex={-1}
      onScroll={measure}
      onKeyDown={onKeyDown}
      style={{
        height,
        overflowY: 'auto',
        overflowX: 'hidden',
        maskImage: mask,
        WebkitMaskImage: mask,
        outline: 'none',
        ...style,
      }}
    >
      {children}
    </div>
  );
}

// A list section's head (700 12 inkDim), aligned to the art at x 8.
export function ListHead({ children, trailing }) {
  return (
    <div
      style={{
        display: 'flex',
        alignItems: 'center',
        height: 30,
        padding: '0 8px',
        fontSize: 12,
        fontWeight: 700,
        color: 'var(--isla-inkDim)',
      }}
    >
      <span style={{ flex: 1 }}>{children}</span>
      {trailing}
    </div>
  );
}
