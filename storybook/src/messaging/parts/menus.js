// The right click menus every chat app shares (a chat in the list, a message in the thread) and the patch each item sends.
import { chatGlyphs as g } from './glyphs.js';
import {
  chatOf,
  deleteMessage,
  markChat,
  messageOf,
  muteChat,
  openChat,
  pinChat,
  pinMessage,
  toast,
  toggleReaction,
} from './chat-model.js';

export const quickReactions = ['👍', '❤️', '😂', '🎉', '👀'];
const reactionNames = { '👍': 'Like', '❤️': 'Love', '😂': 'Funny', '🎉': 'Celebrate', '👀': 'Looking' };

// A chat row's menu. `extra` items go before the danger zone.
export function chatMenu(chat, extra = []) {
  const unread = chat.unread || chat.marked;
  return [
    { text: 'Open', glyph: g.openInNew, shortcut: 'Enter', action: 'open' },
    { text: unread ? 'Mark as read' : 'Mark as unread', glyph: g.messageOutline, action: unread ? 'read' : 'unread' },
    { text: chat.pinned ? 'Unpin' : 'Pin to top', glyph: chat.pinned ? g.pinOff : g.pin, action: 'pinChat' },
    { text: chat.muted ? 'Unmute' : 'Mute', glyph: chat.muted ? g.bellOutline : g.bellOff, action: 'mute' },
    ...extra,
    { separator: true },
    { text: 'Archive', glyph: g.archive, action: 'archive' },
    { text: 'Delete chat', glyph: g.trash, danger: true, action: 'deleteChat' },
  ];
}

// A message's menu: reply and react first (the two things people do
// most), copy, forward, pin; edit and delete only on my own.
export function messageMenu(message, { thread = false } = {}) {
  const own = message.from === 'me';
  return [
    { header: 'React' },
    ...quickReactions.slice(0, 4).map((e) => ({
      text: `${e}  ${reactionNames[e]}`,
      action: `react:${e}`,
      checked: (message.reactions ?? []).some((r) => r.e === e && r.mine),
    })),
    { separator: true },
    { text: 'Reply', glyph: g.reply, shortcut: 'R', action: 'reply' },
    ...(thread ? [{ text: 'Reply in thread', glyph: g.thread, shortcut: 'T', action: 'thread' }] : []),
    { text: 'Copy text', glyph: g.copy, shortcut: 'Ctrl C', action: 'copy', enabled: Boolean(message.text) },
    { text: 'Forward', glyph: g.forward, action: 'forward' },
    { text: message.pinned ? 'Unpin' : 'Pin', glyph: message.pinned ? g.pinOff : g.pin, action: 'pin' },
    ...(own ? [{ text: 'Edit', glyph: g.pencil, shortcut: 'E', action: 'edit' }] : []),
    ...(own ? [{ separator: true }, { text: 'Delete', glyph: g.trash, danger: true, action: 'delete' }] : []),
  ];
}

// The items a scripted or live menu shows for the state.
export function menuItemsOf(st, options) {
  const m = st.menu;
  if (!m) return [];
  if (m.kind === 'chat') return chatOf(st, m.id) ? chatMenu(chatOf(st, m.id)) : [];
  const message = messageOf(st, m.id, m.chat ?? st.chat);
  return message ? messageMenu(message, options) : [];
}

function chatAction(st, action, id, at) {
  const name = chatOf(st, id)?.name ?? 'Chat';
  const table = {
    open: () => openChat(st, id),
    read: () => markChat(st, id, false),
    unread: () => markChat(st, id, true),
    pinChat: () => pinChat(st, id),
    mute: () => muteChat(st, id, at),
    archive: () => ({
      chats: st.chats.map((c) => (c.id === id ? { ...c, archived: true } : c)),
      chat: st.chat === id ? null : st.chat,
      menu: null,
      ...toast(`${name} archived`, g.archive, at),
      undo: { chats: st.chats, chat: st.chat },
    }),
    deleteChat: () => ({
      chats: st.chats.filter((c) => c.id !== id),
      chat: st.chat === id ? null : st.chat,
      menu: null,
      ...toast(`${name} deleted`, g.trash, at),
      undo: { chats: st.chats, chat: st.chat },
    }),
  };
  return (table[action] ?? (() => ({ menu: null })))();
}

function messageAction(st, action, id, at) {
  if (action.startsWith('react:')) return toggleReaction(st, id, action.slice(6), at);
  const table = {
    reply: () => ({ replyTo: id, menu: null }),
    thread: () => ({ thread: id, menu: null }),
    copy: () => ({ menu: null, ...toast('Copied', g.copy, at) }),
    forward: () => ({ menu: null, switcher: { query: '', sel: 0, forward: id } }),
    pin: () => pinMessage(st, id, at),
    edit: () => ({ draft: messageOf(st, id)?.text ?? '', menu: null, editing: id }),
    delete: () => ({ ...deleteMessage(st, id, at), undo: { messages: st.messages } }),
  };
  return (table[action] ?? (() => ({ menu: null })))();
}

// The patch the menu's `item` sends at story time `at`.
export function menuPatch(st, item, at) {
  if (!st.menu || !item?.action) return { menu: null };
  return st.menu.kind === 'chat'
    ? chatAction(st, item.action, st.menu.id, at)
    : messageAction(st, item.action, st.menu.id, at);
}
