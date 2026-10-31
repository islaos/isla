// Telegram's store: the open chat, the folder and search, unread counts, and the helpers the view, the samples and the replies share.
(function () {
  'use strict';

  const tg = window.IslaParts.tg;
  const { CHATS } = tg;

  const FOLDERS = [
    { id: 'all', name: 'All chats' },
    { id: 'personal', name: 'Personal' },
    { id: 'group', name: 'Groups' },
    { id: 'channel', name: 'Channels' },
  ];

  const state = { current: 'ines', folder: 'all', query: '', delivered: {}, seq: CHATS.length };

  const chat = (id) => CHATS.find((c) => c.id === id);
  const last = (c) => c.thread[c.thread.length - 1];
  const inFolder = (c, folder) => folder === 'all' || c.kind === folder;

  // The chat list: the folder's chats matching the search, pinned first.
  function visible() {
    const q = state.query.trim().toLowerCase();
    return CHATS.filter((c) => inFolder(c, state.folder) && (!q || c.name.toLowerCase().includes(q))).sort(
      (a, b) => (b.pinned ? 1 : 0) - (a.pinned ? 1 : 0) || b.seq - a.seq
    );
  }

  // Unread chats in a folder, its tab's badge.
  const folderUnread = (folder) => CHATS.filter((c) => inFolder(c, folder) && c.unread && !c.muted).length;

  function add(id, msg, unread) {
    const c = chat(id);
    c.thread.push(msg);
    c.seq = ++state.seq;
    if (!unread || state.current === id) return;
    c.unread += 1;
    if (msg.mention) c.mention = true;
  }

  function open(id) {
    const c = chat(id);
    state.current = id;
    c.unread = 0;
    c.mention = false;
    if (!inFolder(c, state.folder)) state.folder = 'all';
  }

  Object.assign(tg, { FOLDERS, state, chat, last, visible, folderUnread, add, open });
})();
