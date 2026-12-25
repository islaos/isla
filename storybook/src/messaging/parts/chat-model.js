// The chat family's state and its pure patches: open a chat, send, receive, react, reply, mark, pin, mute and the toasts they leave, shared by the four apps.
import { shellBase } from '../../shell/data/shell-state.js';

// `open` the island shows the app; `loading` the page is still loading;
// `chat` the open chat id; `cursor` the keyboard row; `chats` the list;
// `messages` {chatId: [message]}; `typing` {chat, who}; `draft` the
// composer; `replyTo` a message id; `hover` the message with its toolbar;
// `menu` {kind, id, x, y, bounds}; `switcher` {query, sel}; `toast`
// {text, glyph, at}; `filter` the list chip; `folded` the list drawer.
export const chatBase = {
  ...shellBase,
  open: true,
  loading: false,
  chat: null,
  cursor: 0,
  chats: [],
  messages: {},
  typing: null,
  draft: '',
  replyTo: null,
  hover: null,
  menu: null,
  switcher: null,
  toast: null,
  filter: 'all',
  folded: false,
  thread: null,
  call: null,
  back: [],
};

// The clock label new messages carry (the shell's fixtures say 14:32).
export const nowLabel = '14:32';

export const chatOf = (st, id) => st.chats.find((c) => c.id === id);
export const messagesOf = (st, id = st.chat) => st.messages[id] ?? [];
export const messageOf = (st, id, chat = st.chat) => messagesOf(st, chat).find((m) => m.id === id);
export const unreadTotal = (st) => st.chats.reduce((n, c) => n + (c.muted ? 0 : (c.unread ?? 0)), 0);

const mapChat = (st, id, fn) => st.chats.map((c) => (c.id === id ? { ...c, ...fn(c) } : c));
const mapMessage = (st, chat, id, fn) => ({
  ...st.messages,
  [chat]: messagesOf(st, chat).map((m) => (m.id === id ? { ...m, ...fn(m) } : m)),
});

// Opening a chat reads it and remembers the one before for Alt+Left.
export function openChat(st, id) {
  const back = st.chat && st.chat !== id ? [...st.back, st.chat].slice(-8) : st.back;
  return {
    chat: id,
    cursor: Math.max(
      0,
      st.chats.findIndex((c) => c.id === id),
    ),
    chats: mapChat(st, id, () => ({ unread: 0, mentions: 0, marked: false })),
    back,
    replyTo: null,
    hover: null,
    menu: null,
    switcher: null,
    draft: '',
  };
}

export const goBack = (st) =>
  st.back.length ? { ...openChat(st, st.back[st.back.length - 1]), back: st.back.slice(0, -1) } : { chat: null };

export const toast = (text, glyph, at) => ({ toast: { text, glyph, at } });

// A message of mine at story time `at` (its reveal plays from there).
export function sendText(st, at, text = st.draft) {
  const body = text.trim();
  if (!body || !st.chat) return {};
  const message = {
    id: `me-${Math.round(at * 1000)}`,
    from: 'me',
    text: body,
    time: nowLabel,
    at,
    reply: st.replyTo ?? undefined,
    status: 'sent',
  };
  return {
    messages: { ...st.messages, [st.chat]: [...messagesOf(st), message] },
    chats: mapChat(st, st.chat, () => ({ preview: `You: ${body}`, time: nowLabel })),
    draft: '',
    replyTo: null,
    hover: null,
  };
}

// Someone else's message landing in `chat`; unread unless it is open.
export function receive(st, chat, message, at) {
  const open = st.chat === chat;
  return {
    messages: { ...st.messages, [chat]: [...messagesOf(st, chat), { time: nowLabel, ...message, at }] },
    chats: mapChat(st, chat, (c) => ({
      preview: message.text,
      time: nowLabel,
      unread: open ? 0 : (c.unread ?? 0) + 1,
    })),
    typing: st.typing?.chat === chat ? null : st.typing,
  };
}

// Adds my `emoji` to a message, or takes it back when it is already mine.
export function toggleReaction(st, id, emoji, at, chat = st.chat) {
  return {
    messages: mapMessage(st, chat, id, (m) => {
      const list = m.reactions ?? [];
      const hit = list.find((r) => r.e === emoji);
      if (hit?.mine)
        return {
          reactions: list.map((r) => (r.e === emoji ? { ...r, n: r.n - 1, mine: false } : r)).filter((r) => r.n > 0),
        };
      if (hit) return { reactions: list.map((r) => (r.e === emoji ? { ...r, n: r.n + 1, mine: true, at } : r)) };
      return { reactions: [...list, { e: emoji, n: 1, mine: true, at }] };
    }),
    menu: null,
  };
}

export const pinMessage = (st, id, at) => ({
  messages: mapMessage(st, st.chat, id, (m) => ({ pinned: !m.pinned })),
  menu: null,
  ...toast(messageOf(st, id)?.pinned ? 'Unpinned' : 'Pinned to the chat', 0xf0403, at),
});
export const deleteMessage = (st, id, at) => ({
  messages: { ...st.messages, [st.chat]: messagesOf(st).filter((m) => m.id !== id) },
  menu: null,
  ...toast('Message deleted', 0xf0a7a, at),
});
export const markChat = (st, id, unread) => ({
  chats: mapChat(st, id, (c) => ({ unread: unread ? Math.max(1, c.unread ?? 0) : 0, marked: unread })),
  menu: null,
});
export const pinChat = (st, id) => ({ chats: mapChat(st, id, (c) => ({ pinned: !c.pinned })), menu: null });
export const muteChat = (st, id, at) => ({
  chats: mapChat(st, id, (c) => ({ muted: !c.muted })),
  menu: null,
  ...toast(chatOf(st, id)?.muted ? 'Notifications on' : 'Muted for 8 hours', 0xf009b, at),
});

// The list a chip and the search show: pinned first, then as given.
export function visibleChats(st) {
  const q = (st.search ?? '').trim().toLowerCase();
  const pass = (c) => {
    if (st.filter === 'unread' && !(c.unread || c.marked)) return false;
    if (st.filter === 'groups' && c.kind !== 'group') return false;
    return !q || c.name.toLowerCase().includes(q) || (c.preview ?? '').toLowerCase().includes(q);
  };
  const shown = st.chats.filter((c) => !c.archived && pass(c));
  return [...shown.filter((c) => c.pinned), ...shown.filter((c) => !c.pinned)];
}

// The switcher's matches: every chat whose name holds the query.
export function switcherMatches(st) {
  const q = (st.switcher?.query ?? '').trim().toLowerCase();
  const all = [...st.chats].sort((a, b) => (b.unread ?? 0) - (a.unread ?? 0));
  return (q ? all.filter((c) => c.name.toLowerCase().includes(q)) : all).slice(0, 7);
}
