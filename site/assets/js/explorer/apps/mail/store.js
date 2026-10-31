// Mail's store (MailStore.qml and store/): the boxes with their counts, the listed conversations, Gmail's triage acts with Undo, sending.
(function () {
  'use strict';

  const S = window.IslaParts.mailSamples;
  const ME = S.ME;
  const threads = S.threads();
  let seq = 0;

  const mine = (p) => !!p && p.email === ME.email;
  const kept = (t) => t.box !== 'spam' && t.box !== 'trash';

  // Which list a conversation shows in (box-items.js roles and labels).
  const IN = {
    inbox: (t) => t.box === 'inbox',
    starred: (t) => !!t.starred && kept(t),
    important: (t) => !!t.important && kept(t),
    sent: (t) => kept(t) && !t.draft && t.messages.some((m) => mine(m.from)),
    drafts: (t) => !!t.draft,
    spam: (t) => t.box === 'spam',
    trash: (t) => t.box === 'trash',
    all: (t) => kept(t) && !t.draft,
  };
  const inBox = (t, box) => (IN[box] ? IN[box](t) : kept(t) && (t.labels || []).includes(box));

  // Acts.js: what each op sets, its inverse and its toast words.
  const MOVES = { archive: 'archive', unarchive: 'inbox', trash: 'trash', untrash: 'inbox', spam: 'spam', notSpam: 'inbox' };
  const FLAGS = { read: { unread: false }, unread: { unread: true }, star: { starred: true }, unstar: { starred: false } };
  const INVERSE = { archive: 'unarchive', trash: 'untrash', spam: 'notSpam', read: 'unread', unread: 'read', star: 'unstar', unstar: 'star' };
  const DONE = {
    archive: 'Archived', unarchive: 'Moved to Inbox', trash: 'Moved to Trash', untrash: 'Moved out of Trash',
    spam: 'Marked as spam', notSpam: 'Marked as not spam', read: 'Marked as read', unread: 'Marked as unread',
    star: 'Starred', unstar: 'Star removed',
  };
  const PLURAL = { archive: 'archived', trash: 'moved to Trash', spam: 'marked as spam' };

  const listeners = new Set();
  const changed = () => listeners.forEach((fn) => fn());

  const find = (id) => threads.find((t) => t.id === id) || null;
  const last = (t) => t.messages[t.messages.length - 1];

  // A row of the list: senders (me as "me"), count, subject, snippet, date.
  function row(t) {
    const people = [];
    for (const m of t.messages) {
      const who = mine(m.from) ? { name: 'me', email: ME.email } : m.from;
      if (!people.some((p) => p.email === who.email)) people.push(who);
    }
    const end = last(t);
    const snippet = end.text.replace(/\s+/g, ' ').slice(0, 140);
    return Object.assign({}, t, { people, count: t.messages.length, date: end.date, snippet });
  }

  function words(t) {
    return [t.subject].concat(t.messages.map((m) => m.text + ' ' + m.from.name + ' ' + m.from.email)).join(' ').toLowerCase();
  }

  // The listed conversations of `view` ({ box, category, query }), newest first.
  function list(view) {
    const q = (view.query || '').trim().toLowerCase();
    return threads
      .filter((t) => (q ? !t.draft && t.box !== 'spam' && t.box !== 'trash' && words(t).includes(q) : inBox(t, view.box)))
      .filter((t) => q || view.box !== 'inbox' || !view.category || t.category === view.category)
      .map(row)
      .sort((a, b) => b.date - a.date);
  }

  // The boxes with their counts (box-items.js: unread for Inbox, categories,
  // Spam and labels; the total of Drafts).
  function counts() {
    const unread = (fn) => threads.filter((t) => fn(t) && t.unread).length;
    const cats = {};
    for (const c of ['primary', 'promotions', 'social', 'updates', 'forums']) cats[c] = unread((t) => t.box === 'inbox' && t.category === c);
    const labels = [...new Set(threads.flatMap((t) => t.labels || []))].sort();
    return {
      inbox: unread(IN.inbox),
      spam: unread(IN.spam),
      drafts: threads.filter(IN.drafts).length,
      categories: cats,
      labels: labels.map((name) => ({ name, count: unread((t) => inBox(t, name)) })),
    };
  }

  // Runs `op` on `ids`; returns the toast { text, undo } (Undo for the moves).
  function act(op, ids) {
    const list = ids.map(find).filter(Boolean);
    if (!list.length) return null;
    const before = list.map((t) => ({ t, box: t.box, unread: t.unread, starred: t.starred }));
    for (const t of list) {
      if (MOVES[op]) t.box = MOVES[op];
      Object.assign(t, FLAGS[op] || {});
    }
    changed();
    const text = list.length > 1 && PLURAL[op] ? list.length + ' ' + PLURAL[op] : DONE[op];
    const undo = MOVES[op] && INVERSE[op] ? () => {
      for (const b of before) Object.assign(b.t, { box: b.box, unread: b.unread, starred: b.starred });
      changed();
    } : null;
    return { text, undo };
  }

  // MailOut: a reply lands at the end of its conversation (and so in Sent).
  function send(draft, threadId) {
    const t = find(threadId);
    const message = { from: ME, to: draft.to, cc: draft.cc || [], date: Date.now(), text: draft.text || '' };
    if (t && draft.mode !== 'forward') t.messages.push(message);
    else threads.push({ id: 'sent-' + ++seq, box: 'archive', category: '', subject: draft.subject, messages: [message] });
    changed();
  }

  // A new message in the Inbox (a sample's `deliver`), once per id.
  function arrive(id, message, extra) {
    if (find(id)) return find(id);
    const t = Object.assign({ id, box: 'inbox', category: 'primary', unread: true, subject: message.subject, messages: [] }, extra || {});
    t.messages.push({ from: message.from, to: [ME], cc: [], date: Date.now(), text: message.text });
    threads.push(t);
    changed();
    return t;
  }

  function markRead(id) {
    const t = find(id);
    if (t && t.unread) {
      t.unread = false;
      changed();
    }
  }

  window.IslaParts.mailStore = {
    ME, mine, find, list, counts, act, send, arrive, markRead,
    watch(fn) {
      listeners.add(fn);
      return () => listeners.delete(fn);
    },
  };
})();
