// The master's handlers, then the few the playground replaces so every tile, row and note opens its real app.
import { glyphs } from '../../kit/core/glyphs.js';
import { menuSpot, shellAct } from '../../shell/flows/shell-act.js';
import { menuPatch, menuTarget, toast } from '../../shell/flows/shell-actions.js';
import { openPatch } from '../state.js';

export function playAct(m, msend, stage) {
  const base = shellAct(m, msend, stage);
  const openApp = (id, from = 'hub', sel = 0, page) => msend((cur) => openPatch(cur, id, from, sel, page));
  const say = (text, glyph = glyphs.openInNew) => msend(toast(text, glyph, 'neutral'));
  const openGlance = (g) =>
    g?.id === 'calendar' ? openApp('calendar') : say(g ? `Opening ${g.title}` : 'Every glance opens in the full view');
  const searchTools = {
    search: () => msend({ view: 'launcher', query: '', sel: 0, menu: null }),
    settings: () => openApp('settings'),
    features: () => openApp('control'),
  };
  const launcherRun = (item, i, mode) => {
    if (mode.id === 'apps' && item?.kind === 'app') return openApp(item.id, 'launcher', i);
    if (mode.id === 'apps' && item?.kind === 'setting') return openApp('settings', 'launcher', i, item.id);
    return base.launcher.run(item, i, mode);
  };
  const act = {
    ...base,
    openApp: (a) => openApp(a.id),
    openNote: (n) => (n.target ? openApp(n.target) : say(`Opening ${n.app}`)),
    openGlance,
    tool: (id) =>
      searchTools[id] ? searchTools[id]() : say(`${id[0].toUpperCase()}${id.slice(1)} opens in its own window`),
    launcher: { ...base.launcher, run: launcherRun },
    // Hovering the resting pill expands it only when Settings > Island > On hover says Expand.
    hover: (hot) =>
      m.view === 'rest' && m.sub.settings.prefs.hover === 'expand' && msend({ form: hot ? 'full' : 'minimal' }),
    // PillInput.qml: right click opens the glance on screen's menu at the pointer, middle click jumps to Home.
    pillMenu: (e) => (e.preventDefault(), msend({ menu: { kind: 'home', id: 'home', ...menuSpot(e, stage.current) } })),
    pillHome: () => msend({ menu: null }),
    trigger: (item) => {
      const target = menuTarget(m);
      const kind = m.menu?.kind;
      if (item.action === 'open' && kind === 'app') return openApp(target.id);
      if (item.action === 'open' && kind === 'note') return act.openNote(target);
      if (item.action === 'open' && kind === 'glance') return openGlance(target);
      if (item.action === 'run' && kind === 'result') return launcherRun(target, m.sel, { id: 'apps' });
      return msend(menuPatch(m, item.action));
    },
  };
  return { act, openApp };
}
