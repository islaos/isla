// The right click on the island's pill, as the shell does it (shell/pill/glances/PillInput.qml): the glance on screen lists its quick actions at the pointer, a middle click jumps to Home. At rest the glance is Home (glances/home/HomeGlance.qml); a notification glance keeps its own list in notifications/history/notes-menu.js.
import { glyphs } from '../kit/core/glyphs.js';
import { toast } from '../shell/flows/shell-actions.js';

const glyph = { bellOutline: 0xf009c, bell: 0xf009a, island: 0xf104f, pinOn: 0xf0403, pinOff: 0xf0931 };

// HomeGlance.actions, in its order, over the master state `m`: the labels
// and glyphs of Do not disturb and Pin follow what they are now.
export function homeItems(m) {
  const pinned = m.sub.settings.prefs.pin;
  return [
    { header: `Home, ${m.now.clock}` },
    { text: 'Edit glances', glyph: glyphs.pencil, action: 'edit' },
    { text: 'Do not disturb', glyph: m.dnd ? glyphs.bellOff : glyph.bellOutline, action: 'dnd' },
    { text: 'Pin expanded pill', glyph: pinned ? glyph.pinOn : glyph.pinOff, action: 'pin' },
    { text: 'Notifications', glyph: glyph.bell, action: 'notifications' },
    { text: 'Island settings', glyph: glyph.island, action: 'settings' },
  ];
}

// What each Home row does, on the playground's handlers: `msend` the master
// send and `openApp(id, from, sel, page)`.
export function homeTrigger(m, { msend, openApp }) {
  const run = {
    edit: () => msend(toast('Hold the pill to edit glances', glyphs.pencil, 'neutral')),
    dnd: () =>
      msend({
        dnd: !m.dnd,
        ...toast(m.dnd ? 'Do not disturb is off' : 'Do not disturb is on', glyphs.bellOff, 'neutral'),
      }),
    pin: () =>
      msend((cur) => ({
        sub: {
          ...cur.sub,
          settings: { ...cur.sub.settings, prefs: { ...cur.sub.settings.prefs, pin: !cur.sub.settings.prefs.pin } },
        },
      })),
    notifications: () => msend({ view: 'hub', expanded: true, menu: null, hoverStatus: -1, form: 'minimal' }),
    settings: () => openApp('settings', 'direct', 0, 'island'),
  };
  return (item) => run[item.action]?.();
}
