// The Settings sidebar: Close and the title, the four groups of pages, a selection that slides between them, arrow keys with a roving tab stop, and a right click menu per page.
import { useEffect, useRef } from 'react';
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { FocusRing, StateFills, bare } from '../../kit/core/Layers.jsx';
import { mergeHandlers, usePressable } from '../../kit/core/use-press.js';
import { Glyph } from '../../pill/content/bits.jsx';
import { changesOf } from '../../pill/motion/deck.js';
import { ease, tweenAt } from '../../pill/motion/tween.js';
import { g } from '../parts/glyphs-extra.js';
import { pages, sections } from './page-registry.jsx';

// SettingsApp.qml: the sidebar 240 wide at (12, 12), radius 16, `raised`,
// padding 8; a 40 px title row; group labels 11 bold; SideItem 32 tall,
// glyph 18, text 13 at x 44, radius 8. Proposed: items 2 apart, labels
// 28 tall, so the selection's spot is a sum.
export const sideSpec = {
  x: 12,
  y: 12,
  width: 240,
  radius: 16,
  pad: 8,
  title: 40,
  label: 28,
  item: 32,
  gap: 2,
  slideMs: 240,
};

function yOf(id) {
  let y = sideSpec.title + 4;
  for (const s of sections) {
    y += sideSpec.label;
    for (const p of s.pages) {
      if (p.id === id) return y;
      y += sideSpec.item + sideSpec.gap;
    }
  }
  return y;
}

function SideItem({ p, current, focused, act, onKey }) {
  const { handlers, look } = usePressable({ forced: focused ? { focus: true } : undefined }, 'row');
  return (
    <button
      type="button"
      data-page={p.id}
      aria-current={current ? 'page' : undefined}
      tabIndex={current ? 0 : -1}
      onClick={() => act.page(p.id)}
      onContextMenu={act.menu('side', p.id)}
      {...mergeHandlers(handlers, { onKeyDown: onKey })}
      style={{
        ...bare,
        width: '100%',
        height: sideSpec.item,
        marginBottom: sideSpec.gap,
        borderRadius: 8,
        display: 'flex',
        alignItems: 'center',
        cursor: 'pointer',
        transform: `scale(${look.scale})`,
      }}
    >
      <StateFills hover={current ? 0 : look.hover} press={look.press} radius={8} />
      <Glyph
        code={p.glyph}
        size={18}
        color={current ? 'var(--isla-accent)' : 'var(--isla-inkDim)'}
        style={{ position: 'absolute', left: 13 }}
      />
      <span
        style={{
          position: 'absolute',
          left: 44,
          right: 8,
          fontSize: 13,
          fontWeight: current ? 700 : 400,
          color: 'var(--isla-ink)',
          whiteSpace: 'nowrap',
          overflow: 'hidden',
          textOverflow: 'ellipsis',
          textAlign: 'left',
        }}
      >
        {p.title}
      </span>
      <FocusRing level={look.focus} radius={8} offset={-1} />
    </button>
  );
}

// Up and Down move the selection and the focus with it (the page opens
// as you go, as the sidebar is the app's tab list); Home and End jump.
function keysFor(id, act, list) {
  return (e) => {
    const i = pages.findIndex((p) => p.id === id);
    const to = { ArrowDown: i + 1, ArrowUp: i - 1, Home: 0, End: pages.length - 1 }[e.key];
    if (to == null || to < 0 || to >= pages.length) return;
    e.preventDefault();
    act.page(pages[to].id);
    list.current?.querySelector(`[data-page="${pages[to].id}"]`)?.focus({ preventScroll: true });
  };
}

// Keeps the current page in view inside the sidebar only (never the
// docs page around the story).
function useKeepInView(list, page) {
  useEffect(() => {
    const el = list.current;
    if (!el) return;
    const top = yOf(page) + sideSpec.pad;
    if (top < el.scrollTop + 56) el.scrollTop = Math.max(0, top - 56);
    else if (top + sideSpec.item > el.scrollTop + el.clientHeight - 40)
      el.scrollTop = top + sideSpec.item - el.clientHeight + 40;
  }, [list, page]);
}

export function Sidebar({ history, time, st, act }) {
  const list = useRef(null);
  useKeepInView(list, st.page);
  const y = tweenAt(
    changesOf(history, (s) => yOf(s.page)),
    time,
    () => ({ duration: sideSpec.slideMs / 1000, ease: ease.outCubic }),
  );
  const s = sideSpec;
  return (
    <nav
      aria-label="Settings pages"
      style={{
        position: 'absolute',
        left: s.x,
        top: s.y,
        bottom: s.y,
        width: s.width,
        borderRadius: s.radius,
        background: 'var(--isla-raised)',
        overflow: 'hidden',
      }}
    >
      <div
        ref={list}
        style={{
          position: 'absolute',
          inset: 0,
          overflowY: 'auto',
          padding: s.pad,
          maskImage: 'linear-gradient(to bottom, #000 calc(100% - 28px), transparent)',
        }}
      >
        <div
          style={{
            position: 'sticky',
            top: 0,
            zIndex: 1,
            height: s.title,
            margin: `${-s.pad}px ${-s.pad}px 0`,
            padding: `${s.pad}px ${s.pad}px 0`,
            display: 'flex',
            alignItems: 'center',
            gap: 8,
            background: 'var(--isla-raised)',
          }}
        >
          {act.hosted ? null : (
            <CircleButton
              glyph={g.close}
              label="Close Settings"
              size={32}
              variant="quiet"
              onPress={() => act.open('rest')}
            />
          )}
          <h1 style={{ margin: 0, fontSize: 15, fontWeight: 700, paddingLeft: act.hosted ? 6 : 0 }}>Settings</h1>
        </div>
        <div style={{ position: 'relative', paddingTop: 4 }}>
          <span
            aria-hidden="true"
            style={{
              position: 'absolute',
              left: 0,
              right: 0,
              top: y - s.title,
              height: s.item,
              borderRadius: 8,
              background: 'var(--isla-selected)',
            }}
          />
          {sections.map((sec) => (
            <div key={sec.label} role="group" aria-label={sec.label}>
              <div
                style={{
                  height: s.label,
                  display: 'flex',
                  alignItems: 'flex-end',
                  padding: '0 12px 6px',
                  boxSizing: 'border-box',
                  fontSize: 11,
                  fontWeight: 700,
                  color: 'var(--isla-inkFaint)',
                }}
              >
                {sec.label}
              </div>
              {sec.pages.map((p) => (
                <SideItem
                  key={p.id}
                  p={p}
                  current={p.id === st.page}
                  focused={st.focus === `side:${p.id}`}
                  act={act}
                  onKey={keysFor(p.id, act, list)}
                />
              ))}
            </div>
          ))}
        </div>
      </div>
    </nav>
  );
}
