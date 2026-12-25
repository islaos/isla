// The visitor's side of the playground: the painted wallpaper behind the island and a small hint bar (what to try, the shortcuts, a sample notification, a way back to the start). The developer panel is the other way to run the same island.
import { useEffect, useRef, useState } from 'react';
import { Button } from '../kit/buttons/Button.jsx';
import { shortcuts } from './keys.js';

// The kinds the bar's button and the first automatic message cycle through.
export const demoKinds = ['whatsapp', 'slack', 'calendar', 'discord', 'telegram', 'system', 'mail'];

const mac = typeof navigator !== 'undefined' && /Mac|iPhone|iPad/.test(navigator.platform ?? '');
const altName = mac ? 'Option' : 'Alt';
const keyOf = (alt) => alt.replace('Alt', altName);

// The site that embeds this story, and any local one while developing.
const hostOk = (origin) => origin === 'https://islaos.org' || /^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/.test(origin);

// `view` is the island's master view; `onTheme(variant)` runs when the embedding page switches its theme.
export function useDemoHost({ enabled, onTheme }) {
  const [focused, setFocused] = useState(true);
  const live = useRef(onTheme);
  live.current = onTheme;

  useEffect(() => {
    if (!enabled) return undefined;
    const sync = () => setFocused(document.hasFocus());
    sync();
    window.addEventListener('focus', sync);
    window.addEventListener('blur', sync);
    const onMessage = (e) => {
      if (e.source !== window.parent || !hostOk(e.origin)) return;
      const d = e.data;
      if (d && d.type === 'isla-theme' && (d.theme === 'light' || d.theme === 'dark')) live.current(d.theme);
    };
    window.addEventListener('message', onMessage);
    // Tells the page the desk is up, so it can swap its loading poster for it.
    if (window.parent !== window) window.parent.postMessage({ type: 'isla-demo-ready' }, '*');
    return () => {
      window.removeEventListener('focus', sync);
      window.removeEventListener('blur', sync);
      window.removeEventListener('message', onMessage);
    };
  }, [enabled]);

  return { focused };
}

// True while the desk shows on screen (at least 60% of it, in a visible tab). The first message waits for that.
export function useSeen(ref) {
  const [seen, setSeen] = useState(false);
  useEffect(() => {
    const el = ref.current;
    if (!el) return undefined;
    let on = false;
    const update = () => setSeen(on && document.visibilityState === 'visible');
    const io = new IntersectionObserver(
      ([entry]) => {
        on = entry.isIntersecting;
        update();
      },
      { threshold: 0.6 },
    );
    io.observe(el);
    document.addEventListener('visibilitychange', update);
    return () => {
      io.disconnect();
      document.removeEventListener('visibilitychange', update);
    };
  }, [ref]);
  return seen;
}

export function Wallpaper({ variant }) {
  const base = import.meta.env.BASE_URL ?? '/';
  return (
    <div
      aria-hidden="true"
      style={{
        position: 'absolute',
        inset: 0,
        backgroundColor: 'var(--isla-desk)',
        backgroundImage: `url(${base}demo/wallpaper-${variant}.webp)`,
        backgroundSize: 'cover',
        backgroundPosition: '42% 60%',
      }}
    />
  );
}

const keycap = {
  font: '700 11px var(--isla-font)',
  padding: '3px 6px',
  borderRadius: 6,
  background: 'var(--isla-chip)',
  boxShadow: 'inset 0 0 0 1px var(--isla-chipEdge)',
  color: 'var(--isla-ink)',
  whiteSpace: 'nowrap',
};
const dim = { font: '500 12px var(--isla-font)', color: 'var(--isla-inkDim)', whiteSpace: 'nowrap' };

// `view` the island's master view, `focused` whether this frame has the keyboard.
export function DemoHints({ view, focused, onNotify, onReset }) {
  const rest = view === 'rest' || view === 'notif';
  const keys = shortcuts.filter((s) => s.action !== 'clipboard');
  return (
    <div
      role="region"
      aria-label="What to try"
      style={{
        position: 'absolute',
        left: '50%',
        bottom: 18,
        transform: 'translateX(-50%)',
        zIndex: 20,
        display: 'flex',
        alignItems: 'center',
        gap: 14,
        padding: '8px 10px 8px 16px',
        borderRadius: 24,
        background: 'var(--isla-sheet)',
        border: '1px solid var(--isla-line)',
        boxShadow: '0 8px 24px var(--isla-shadow)',
        maxWidth: 'calc(100% - 32px)',
      }}
    >
      <span style={{ ...dim, color: 'var(--isla-ink)', fontWeight: 600 }}>
        {!focused ? 'Click the desktop to use the keys' : rest ? 'Click or right click the island' : 'Esc steps back'}
      </span>
      <span aria-hidden="true" style={{ width: 1, alignSelf: 'stretch', background: 'var(--isla-line)' }} />
      <div style={{ display: 'flex', alignItems: 'center', gap: 14 }}>
        {keys.map((s) => (
          <span key={s.action} style={{ display: 'inline-flex', alignItems: 'center', gap: 6 }}>
            <kbd style={keycap}>{keyOf(s.alt)}</kbd>
            <span style={dim}>
              {s.action === 'launcher'
                ? 'Launcher'
                : s.action === 'hub'
                  ? 'Hub'
                  : s.action === 'control'
                    ? 'Control center'
                    : 'Settings'}
            </span>
          </span>
        ))}
      </div>
      <span aria-hidden="true" style={{ width: 1, alignSelf: 'stretch', background: 'var(--isla-line)' }} />
      <Button size="sm" variant="primary" onPress={onNotify}>
        Send me a message
      </Button>
      <Button size="sm" variant="quiet" onPress={onReset}>
        Start over
      </Button>
    </div>
  );
}
