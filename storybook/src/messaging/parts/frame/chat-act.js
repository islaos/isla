// The Interactive stories' handlers every chat app shares, built over useHistory's `send`: open and close the app, pick a chat, type, send, react, reply, the menus, the switcher and the list's chips.
import { clock } from '../../../clock/clock.js';
import { menuSpot } from '../../../shell/flows/shell-act.js';
import { goBack, openChat, sendText, switcherMatches, toast, toggleReaction } from '../chat-model.js';
import { chatGlyphs as g } from '../glyphs.js';
import { menuPatch } from '../menus.js';

const at = () => clock.get().time;

function switcherAct(st, send) {
  const sw = st.switcher;
  const matches = switcherMatches(st);
  const run = (chat) => {
    if (!chat) return;
    if (sw?.forward) send({ switcher: null, ...toast(`Forwarded to ${chat.name}`, g.forward, at()) });
    else send(openChat(st, chat.id));
  };
  return {
    open: () => send({ switcher: { query: '', sel: 0 }, menu: null }),
    close: () => send({ switcher: null }),
    query: (q) => send({ switcher: { ...sw, query: q, sel: 0 } }),
    move: (d) => send({ switcher: { ...sw, sel: (sw.sel + d + matches.length) % Math.max(1, matches.length) } }),
    select: (i) => send({ switcher: { ...sw, sel: i } }),
    run,
  };
}

// `st` the state now, `send` from useHistory, `stage` a ref to the
// positioned box menus draw in. Every handler sends one patch.
export function chatAct(st, send, stage) {
  return {
    openApp: () => send({ open: true }),
    closeApp: () => send({ open: false, menu: null, switcher: null }),
    openChat: (id) => send(openChat(st, id)),
    closeChat: () => send({ chat: null, replyTo: null, hover: null }),
    back: () => send(goBack(st)),
    menu: (e, kind, id, extra = {}) => {
      e.preventDefault();
      e.stopPropagation();
      send({ menu: { kind, id, ...extra, ...menuSpot(e, stage.current) }, hover: null });
    },
    trigger: (item) => send(menuPatch(st, item, at())),
    closeMenu: () => send({ menu: null }),
    draft: (text) => send({ draft: text }),
    send: () => send(sendText(st, at())),
    react: (id, emoji) => send(toggleReaction(st, id, emoji, at())),
    reply: (id) => send({ replyTo: id, menu: null }),
    cancelReply: () => send({ replyTo: null, editing: null }),
    hover: (id) => st.hover !== id && send({ hover: id }),
    filter: (f) => send({ filter: f }),
    search: (q) => send({ search: q }),
    fold: () => send({ folded: !st.folded }),
    tip: (text, glyph = g.information) => send(toast(text, glyph, at())),
    undo: () => send({ ...st.undo, undo: null, toast: null }),
    patch: (p) => send(typeof p === 'function' ? p(st, at()) : p),
    switcher: switcherAct(st, send),
  };
}

// The keys the page answers wherever focus is: Ctrl+K the switcher,
// Ctrl+B folds the list (drawer.js), Alt+Left the chat before
// (keys.js). Escape peels one layer: the switcher, a reply or edit, a
// thread, a call, a status update, then the open chat (WhatsApp Web's own Esc); the page keeps it,
// as WebAppView.qml leaves Esc to the page.
export function chatKeys(st, act) {
  return (e) => {
    if (!act.patch || st.menu) return;
    const ctrl = e.ctrlKey || e.metaKey;
    const k = e.key.toLowerCase();
    if (ctrl && k === 'k') return (e.preventDefault(), st.switcher ? act.switcher.close() : act.switcher.open());
    if (ctrl && k === 'b' && act.foldable) return (e.preventDefault(), act.fold());
    if (e.altKey && e.key === 'ArrowLeft') return (e.preventDefault(), act.back());
    if (e.key === 'Escape') peel(st, act);
  };
}

// Escape closes the topmost layer only.
function peel(st, act) {
  if (st.switcher) act.switcher.close();
  else if (st.replyTo || st.editing) act.cancelReply();
  else if (st.thread) act.patch({ thread: null });
  else if (st.call) act.patch({ call: null });
  else if (st.watching) act.patch({ watching: null });
  else if (st.chat && act.escCloses) act.closeChat();
}
