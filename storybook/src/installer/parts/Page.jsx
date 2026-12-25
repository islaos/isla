// One page of the installer: the title and what it asks, the content, and the footer with Back, why Next waits, and Next.
import { Button, glyphs } from '../../kit';
import spec from '../installer.spec.json';

const m = spec.main;
const w = spec.window.width - m.x;

const css =
  '@keyframes isla-page{from{opacity:0;transform:translateY(var(--rise))}to{opacity:1;transform:none}}@media (prefers-reduced-motion:reduce){.isla-page{animation:none!important}}';

export function Page({ id, dir = 1, title, subtitle, children, footer }) {
  return (
    <main
      className="isla-page"
      key={id}
      style={{
        position: 'absolute',
        left: m.x,
        top: 0,
        width: w,
        height: '100%',
        '--rise': `${spec.motion.rise * dir}px`,
        animation: `isla-page ${spec.motion.pageMs}ms cubic-bezier(0.2, 0.8, 0.2, 1) both`,
      }}
    >
      <style>{css}</style>
      <header style={{ position: 'absolute', left: m.padX, right: m.padX, top: m.headY }}>
        <h2 style={{ margin: 0, fontSize: 24, lineHeight: '30px', fontWeight: 700, textWrap: 'balance' }}>{title}</h2>
        {subtitle ? (
          <p
            style={{
              margin: '4px 0 0',
              fontSize: 14,
              lineHeight: '20px',
              color: 'var(--isla-inkDim)',
              textWrap: 'pretty',
            }}
          >
            {subtitle}
          </p>
        ) : null}
      </header>
      <div
        style={{
          position: 'absolute',
          left: m.padX - 8,
          right: m.padX - 8,
          top: m.contentY - 6,
          bottom: footer ? m.footer : 24,
          padding: '6px 8px 8px',
          overflowY: 'auto',
          scrollbarWidth: 'thin',
        }}
      >
        {children}
      </div>
      {footer}
    </main>
  );
}

// `blocked` is the sentence for why Next waits (the page says it, so a disabled button is never a mystery).
export function Footer({ canBack, onBack, blocked, label = 'Next', onNext, destructive }) {
  return (
    <footer
      style={{
        position: 'absolute',
        left: m.padX,
        right: m.padX,
        bottom: 0,
        height: m.footer,
        display: 'flex',
        alignItems: 'center',
        gap: 12,
      }}
    >
      <Button variant="quiet" glyph={glyphs.chevronLeft} disabled={!canBack} onPress={onBack}>
        Back
      </Button>
      <span role="status" style={{ flex: 1, textAlign: 'right', fontSize: 12, color: 'var(--isla-inkDim)' }}>
        {blocked}
      </span>
      <Button
        variant={destructive ? 'destructive' : 'primary'}
        trailing={destructive ? undefined : glyphs.chevronRight}
        disabled={Boolean(blocked)}
        onPress={onNext}
      >
        {label}
      </Button>
    </footer>
  );
}
