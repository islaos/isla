// The context menu (shell/ui/ContextMenu.qml): placed at the pointer inside a stage, a submenu beside its row, the keyboard, a press outside to close, and the story-time open and close motion.
import { useEffect, useId, useRef, useState } from 'react';
import { springAt } from '../../motion/spring.js';
import { tweenAt } from '../../pill/motion/tween.js';
import { curves, motion, prefersReducedMotion, useTrack } from '../core/use-track.js';
import { MenuPanel } from './MenuPanel.jsx';
import { closedModel, enterSub, menuKey } from './menu-keys.js';
import { panelHeight, place, placeSub } from './menu-model.js';

// Proposed: a spring scale from 0.96 at the corner nearest the pointer
// with a 120 ms fade in, and a quick 80 ms fade out with no scale, so the
// menu arrives with intent and gets out of the way at once (today it
// fades 0.97 to 1 both ways over OverlayMotion's 200 ms).
export const menuMotion = { fromScale: 0.96, inMs: 120, outMs: 80, spring: motion.overlayIn };

const numeric = (changes) => changes.map((c) => ({ at: c.at, target: c.target ? 1 : 0 }));

function useAppear(open) {
  const { changes, time } = useTrack(open);
  const spring = springAt(numeric(changes), time, menuMotion.spring).value;
  const fade = tweenAt(numeric(changes), time, (_from, to) => ({
    duration: (to ? menuMotion.inMs : menuMotion.outMs) / 1000,
    ease: to ? curves.outCubic : curves.inQuad,
  }));
  const reduced = prefersReducedMotion();
  const grow = open ? Math.min(1, Math.max(0, spring)) : 1;
  return {
    visible: open || fade > 0.001,
    opacity: fade,
    scale: reduced ? 1 : menuMotion.fromScale + (1 - menuMotion.fromScale) * grow,
  };
}

// The submenu's fade since its row last changed.
function useSubFade(sub) {
  const { changes, time } = useTrack(sub);
  const at = changes[changes.length - 1].at;
  return Math.min(1, Math.max(0, (time - at) / (menuMotion.inMs / 1000)));
}

function useMenuModel(open, items, onTrigger, onClose) {
  const [model, setModel] = useState(closedModel);
  useEffect(() => {
    if (open) setModel(closedModel);
  }, [open]);
  const fire = (item) => {
    if (item.sub) return;
    if (typeof item.action === 'function') item.action();
    onTrigger?.(item);
    onClose?.();
  };
  const onKeyDown = (e) => {
    const result = menuKey(model, e.key, items);
    if (!result) return;
    e.preventDefault();
    e.stopPropagation();
    setModel(result.model);
    if (result.close) onClose?.();
    if (result.trigger) fire(result.trigger);
  };
  const light = (i) =>
    setModel((m) =>
      items[i].sub
        ? { ...m, lit: i, sub: i, subLit: -1, deep: false }
        : { ...m, lit: i, sub: -1, subLit: -1, deep: false },
    );
  const press = (i) => (items[i].sub ? setModel((m) => enterSub(m, items, i)) : fire(items[i]));
  const lightSub = (j) => setModel((m) => ({ ...m, subLit: j, deep: true }));
  const pressSub = (j) => fire(items[model.sub].sub[j]);
  return { model, onKeyDown, light, press, lightSub, pressSub };
}

// Focus moves into the menu when it opens and back to whatever had it
// when it closes.
function useFocusHandoff(open, panel) {
  const opener = useRef(null);
  useEffect(() => {
    if (!open) return undefined;
    opener.current = document.activeElement;
    panel.current?.focus({ preventScroll: true });
    return () => opener.current?.focus?.({ preventScroll: true });
  }, [open, panel]);
}

// `open`, `x`, `y` (the press, in stage coordinates), `bounds` ({width,
// height} of the stage), `items` ([{text, glyph, shortcut, danger,
// enabled, checked, action, sub}, {separator}, {header}]), `label`,
// `onTrigger(item)`, `onClose()`. Render it inside a positioned stage.
export function ContextMenu({
  open,
  x = 0,
  y = 0,
  bounds = { width: 9999, height: 9999 },
  items = [],
  label = 'Actions',
  onTrigger,
  onClose,
}) {
  const idBase = useId().replace(/:/g, '');
  const panel = useRef(null);
  const kept = useRef({ items, x, y });
  if (open) kept.current = { items, x, y };
  const shown = kept.current;
  const look = useAppear(open);
  const m = useMenuModel(open, shown.items, onTrigger, onClose);
  const subFade = useSubFade(m.model.sub);
  useFocusHandoff(open, panel);
  if (!look.visible) return null;
  const at = place(shown.x, shown.y, panelHeight(shown.items), bounds);
  const subItems = m.model.sub >= 0 ? shown.items[m.model.sub].sub : null;
  const subAt = subItems ? placeSub(at, shown.items, m.model.sub, subItems, bounds) : null;
  const frame = (spot, opacity) => ({
    left: spot.left,
    top: spot.top,
    opacity,
    transform: `scale(${look.scale})`,
    transformOrigin: spot.origin,
    zIndex: 41,
  });
  return (
    <>
      {open ? (
        <div
          aria-hidden="true"
          onPointerDown={onClose}
          onContextMenu={(e) => {
            e.preventDefault();
            onClose?.();
          }}
          style={{ position: 'absolute', inset: 0, zIndex: 40 }}
        />
      ) : null}
      <MenuPanel
        ref={panel}
        items={shown.items}
        lit={m.model.lit}
        idBase={idBase}
        label={label}
        tabIndex={-1}
        onKeyDown={m.onKeyDown}
        onLight={m.light}
        onTrigger={m.press}
        style={frame(at, look.opacity)}
      />
      {subItems && open ? (
        <MenuPanel
          items={subItems}
          lit={m.model.subLit}
          idBase={`${idBase}s`}
          label={shown.items[m.model.sub].text}
          onLight={m.lightSub}
          onTrigger={m.pressSub}
          style={frame(subAt, Math.min(look.opacity, subFade))}
        />
      ) : null}
    </>
  );
}

// The stage side: a ref for the positioned element the menu draws in and
// `openAt(event, items)` for a right click or the Menu key (Shift+F10),
// which opens it at the pointer or under the focused element.
export function useContextMenu() {
  const stage = useRef(null);
  const [menu, setMenu] = useState({ open: false, x: 0, y: 0, items: [], bounds: { width: 0, height: 0 } });
  const openAt = (event, items, extra = {}) => {
    event.preventDefault();
    const box = stage.current.getBoundingClientRect();
    const keyed = event.type === 'keydown' || (event.clientX === 0 && event.clientY === 0);
    const target = event.currentTarget.getBoundingClientRect();
    const px = keyed ? target.left + 8 : event.clientX;
    const py = keyed ? target.bottom + 4 : event.clientY;
    setMenu({
      open: true,
      x: px - box.left,
      y: py - box.top,
      items,
      bounds: { width: box.width, height: box.height },
      ...extra,
    });
  };
  const close = () => setMenu((m) => ({ ...m, open: false }));
  const menuKeys = (items) => (e) => (e.key === 'ContextMenu' || (e.shiftKey && e.key === 'F10')) && openAt(e, items);
  return { stage, menu, openAt, close, menuKeys };
}
