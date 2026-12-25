// The Settings app inside the island: the sidebar, and the page on the right with its heading, the line under it, the Control center link when it shares a page, and its groups.
import { Button } from '../../kit/buttons/Button.jsx';
import { alive, pageProgress, staggerOf } from '../parts/PageMotion.jsx';
import { Keycap } from '../parts/Marks.jsx';
import { g } from '../parts/glyphs-extra.js';
import { pageOf, pages, stepPage } from './page-registry.jsx';
import { Sidebar, sideSpec } from './Sidebar.jsx';

// SettingsApp.qml: 1000 x 660, radius 28; the page from x 252, heading
// 24 bold at y 24, content from y 76 at most 640 wide. Proposed: a 13 px
// line under the heading says what the page is for, and the content sits
// 28 in from the sidebar so the heading and the groups share one edge.
export const appSpec = {
  width: 1000,
  height: 660,
  radius: 28,
  mainX: sideSpec.x + sideSpec.width,
  padX: 28,
  headY: 24,
  contentY: 80,
  content: 640,
};

export const settingsSize = () => ({ activity: 'app', w: appSpec.width, h: appSpec.height, r: appSpec.radius });

// Proposed: a page the Control center also shows says so, with the keys
// that open it there, as one button.
function AlsoInControl({ p, act }) {
  if (!p.control) return null;
  return (
    <Button
      variant="secondary"
      size="sm"
      glyph={g.tune}
      onPress={() => act.openControl(p.control)}
      aria-label={`Open ${p.title} in the Control center, Super+C`}
    >
      <span style={{ display: 'inline-flex', alignItems: 'center', gap: 8 }}>
        Control center
        <Keycap keys={['Super', 'C']} />
      </span>
    </Button>
  );
}

// Pages crossfade with an 8 px rise (proposed; the sidebar is flat, so
// pages have no direction to slide in).
function PageLayer({ p, history, time, st, act }) {
  const on = (s) => s.view === 'settings' && s.page === p.id;
  if (!alive(history, time, on, 160)) return null;
  const k = pageProgress(history, time, on, 40);
  const look = staggerOf(history, time, on);
  const { Page } = p;
  const a = appSpec;
  return (
    <div
      aria-hidden={on(st) ? undefined : true}
      style={{
        position: 'absolute',
        inset: 0,
        opacity: k,
        transform: `translateY(${((1 - k) * 8).toFixed(2)}px)`,
        pointerEvents: k < 0.5 ? 'none' : undefined,
      }}
    >
      <header
        style={{
          position: 'absolute',
          left: a.padX,
          top: a.headY,
          width: a.content,
          display: 'flex',
          alignItems: 'flex-start',
          gap: 12,
        }}
      >
        <div style={{ flex: 1, minWidth: 0 }}>
          <h2 style={{ margin: 0, fontSize: 24, fontWeight: 700, lineHeight: '30px', letterSpacing: '-0.01em' }}>
            {p.title}
          </h2>
          <p style={{ margin: '2px 0 0', fontSize: 13, color: 'var(--isla-inkDim)' }}>{p.sub}</p>
        </div>
        <AlsoInControl p={p} act={act} />
      </header>
      <div
        style={{
          position: 'absolute',
          left: 0,
          right: 0,
          top: a.contentY,
          bottom: 0,
          overflowY: 'auto',
          padding: `0 ${a.padX}px 24px`,
          boxSizing: 'border-box',
          maskImage: 'linear-gradient(to bottom, transparent, #000 12px, #000 calc(100% - 24px), transparent)',
        }}
      >
        <div style={{ width: a.content, paddingTop: 12 }}>
          <Page st={st} time={time} act={act} look={look} width={a.content - 16} embedded />
        </div>
      </div>
    </div>
  );
}

// Ctrl+Tab / Ctrl+PgDn and their reverses step pages from anywhere in
// the app; Esc is the island's (it closes the app).
function appKeys(st, act) {
  return (e) => {
    const back = (e.key === 'Tab' && e.shiftKey) || e.key === 'PageUp';
    if (!e.ctrlKey || !['Tab', 'PageDown', 'PageUp'].includes(e.key)) return;
    e.preventDefault();
    act.page(stepPage(st.page, back ? -1 : 1));
  };
}

export function SettingsApp({ history, time, state: st, act, width }) {
  const a = appSpec;
  return (
    <div
      role="dialog"
      aria-label={`Settings, ${pageOf(st.page).title}`}
      onKeyDown={appKeys(st, act)}
      style={{ position: 'absolute', top: 0, left: (width - a.width) / 2, width: a.width, height: a.height }}
    >
      <Sidebar history={history} time={time} st={st} act={act} />
      <main style={{ position: 'absolute', left: a.mainX, right: 0, top: 0, bottom: 0 }}>
        {pages.map((p) => (
          <PageLayer key={p.id} p={p} history={history} time={time} st={st} act={act} />
        ))}
      </main>
    </div>
  );
}
