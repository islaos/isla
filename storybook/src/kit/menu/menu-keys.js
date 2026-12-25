// The context menu's keyboard as a pure reducer: arrows, Home and End, Right and Left through a submenu, Enter and Space, Escape and typeahead.
import { selectable, step, typeahead } from './menu-model.js';

// The menu's model: `lit` (the lit row of the menu), `sub` (the row whose
// submenu is open, or -1), `subLit` (the lit row inside it) and `deep`
// (whether the keys go to the submenu).
export const closedModel = { lit: -1, sub: -1, subLit: -1, deep: false };

const first = (items) => step(items, -1, 1);
const last = (items) => step(items, 0, -1);

// The submenu's own keys: Escape and Left leave it (ContextMenu.qml), the
// arrows walk it, Enter and Space trigger.
function subKey(model, key, subItems) {
  if (key === 'Escape' || key === 'ArrowLeft') return { model: { ...model, sub: -1, subLit: -1, deep: false } };
  if (key === 'ArrowDown' || key === 'ArrowUp')
    return { model: { ...model, subLit: step(subItems, model.subLit, key === 'ArrowDown' ? 1 : -1) } };
  if (key === 'Home') return { model: { ...model, subLit: first(subItems) } };
  if (key === 'End') return { model: { ...model, subLit: last(subItems) } };
  if (key === 'Enter' || key === ' ')
    return selectable(subItems[model.subLit]) ? { model, trigger: subItems[model.subLit] } : { model };
  if (key.length === 1) return { model: { ...model, subLit: typeahead(subItems, model.subLit, key) } };
  return null;
}

// Opens the submenu of row `i` with its first row lit.
export function enterSub(model, items, i) {
  return { ...model, lit: i, sub: i, subLit: first(items[i].sub), deep: true };
}

// The menu's walking keys: arrows, Home, End and typeahead, each closing
// any submenu opened by hover.
function walkKey(model, key, items) {
  const to = (lit) => ({ model: { ...model, lit, sub: -1 } });
  if (key === 'ArrowDown' || key === 'ArrowUp') return to(step(items, model.lit, key === 'ArrowDown' ? 1 : -1));
  if (key === 'Home') return to(first(items));
  if (key === 'End') return to(last(items));
  if (key.length === 1 && key !== ' ') return to(typeahead(items, model.lit, key));
  return null;
}

// `{model, trigger?, close?}` for `key`, or null when the menu ignores it.
export function menuKey(model, key, items) {
  if (model.deep && model.sub >= 0) return subKey(model, key, items[model.sub].sub);
  const lit = items[model.lit];
  if (key === 'Escape') return { model, close: true };
  if (key === 'ArrowRight' && lit?.sub) return { model: enterSub(model, items, model.lit) };
  if (key === 'Enter' || key === ' ') {
    if (!selectable(lit)) return { model };
    return lit.sub ? { model: enterSub(model, items, model.lit) } : { model, trigger: lit };
  }
  return walkKey(model, key, items);
}
