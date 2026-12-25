// One menu: the master's, then the notification's, then the open app's.
import { noteMenu } from '../../notifications/history/notes-menu.js';
import { menuItems } from '../../shell/flows/shell-actions.js';
import { homeItems, homeTrigger } from '../pill-menu.js';

export function pickMenu(ctx) {
  const { m, notif, p, def, act, nAct, aAct, msend, openApp } = ctx;
  const appMenu = def && m.view === 'app' ? def.menu(p, aAct) : null;
  return m.menu?.kind === 'home'
    ? {
        open: true,
        spot: m.menu,
        items: homeItems(m),
        label: 'Home actions',
        onTrigger: homeTrigger(m, { msend, openApp }),
        onClose: act.closeMenu,
      }
    : m.menu
      ? {
          open: true,
          spot: m.menu,
          items: menuItems(m),
          label: 'Actions',
          onTrigger: act.trigger,
          onClose: act.closeMenu,
        }
      : notif.menu && m.view === 'notif'
        ? {
            open: true,
            spot: notif.menu,
            items: noteMenu(notif),
            label: 'Notification actions',
            onTrigger: nAct.trigger,
            onClose: nAct.closeMenu,
          }
        : appMenu?.open
          ? {
              open: true,
              spot: p.menu,
              items: appMenu.items,
              label: appMenu.label,
              onTrigger: aAct.trigger,
              onClose: aAct.closeMenu,
            }
          : { open: false, items: [] };
}
