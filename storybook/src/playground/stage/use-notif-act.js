// The notification engine's handlers over its own sub-state; a click on the glance goes straight to the note's app.
import { useMemo } from 'react';
import { glyphs } from '../../kit/core/glyphs.js';
import { notes as noteData } from '../../notifications/data/notes.js';
import { notifAct } from '../../notifications/notif-act.js';
import { toast } from '../../shell/flows/shell-actions.js';
import { openPatch, subSend } from '../state.js';
import { idleNotif } from './layers.jsx';

export function useNotifAct(m, msend, stage) {
  const notif = m.sub.notif;
  const nSend = useMemo(() => subSend(msend, 'notif'), [msend]);
  const nAct = notifAct(notif, nSend, stage);
  const goThrough = () => {
    const note = noteData[notif.note];
    const target = note?.app === 'system' ? 'settings' : note?.app === 'mail' ? null : note?.app;
    const read = notif.items.map((i) => (i.id === notif.note ? { ...i, unread: false } : i));
    if (!target)
      return msend((cur) => ({
        ...toast('Mail opens in its own window', glyphs.openInNew, 'neutral'),
        sub: { ...cur.sub, notif: idleNotif({ ...cur.sub.notif, items: read }) },
      }));
    return msend((cur) => {
      const open = openPatch(cur, target, 'direct');
      return { ...open, sub: { ...open.sub, notif: idleNotif({ ...open.sub.notif, items: read }) } };
    });
  };
  nAct.glance = { ...nAct.glance, open: goThrough };
  return { notif, nSend, nAct };
}
