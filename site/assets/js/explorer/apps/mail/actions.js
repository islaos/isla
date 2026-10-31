// What the Mail view holds beyond the store (MailState.qml): the cursor, the open conversation, the draft, the search and the triage acts on them.
(function () {
  'use strict';

  const F = window.IslaParts.mailFormat;

  // Opening, moving through and leaving conversations.
  function readActs(ctx, ui) {
    const { state, store } = ctx;
    return {
      open(id) {
        if (!id) return;
        state.cursorId = id;
        if (state.openId === id) return;
        ctx.stash();
        state.openId = id;
        state.draft = state.kept[id] || null;
        delete state.kept[id];
        const t = store.find(id);
        t.messages.forEach((m, i) => state.expanded.set(m, i === t.messages.length - 1 || !!m.unread));
        store.markRead(id);
        if (state.draft) ui.composer.open(state.draft);
        ui.render();
        ui.reader.toTop();
      },
      openCursor() {
        const list = ctx.threads();
        if (!state.cursorId && list.length) state.cursorId = list[0].id;
        ctx.open(state.cursorId);
      },
      closeReader() {
        if (!state.openId) return;
        ctx.stash();
        state.openId = '';
        ui.render();
        ui.focusKeys();
      },
      move(delta) {
        const list = ctx.threads();
        if (!list.length) return;
        const at = list.findIndex((t) => t.id === state.cursorId);
        const i = at < 0 ? (delta > 0 ? 0 : list.length - 1) : Math.max(0, Math.min(list.length - 1, at + delta));
        state.cursorId = list[i].id;
        if (state.openId) ctx.open(state.cursorId);
        else ui.render();
      },
      toggleMessage(m) {
        state.expanded.set(m, !state.expanded.get(m));
        ui.render();
      },
    };
  }

  // Archive, Delete, Spam, Star, Mark as unread, with the toast and its Undo.
  function triageActs(ctx, ui) {
    const { state, store } = ctx;
    const toast = (r) => r && ui.toast.show(r.text, r.undo ? 'Undo' : '', r.undo);
    const target = () => store.find(state.openId || state.cursorId);
    function neighbour(id) {
      const list = ctx.threads();
      const i = list.findIndex((t) => t.id === id);
      const next = i < 0 ? null : list[i + 1] || list[i - 1];
      return next ? next.id : '';
    }
    return {
      // The conversation leaves the list; the reader goes back to it.
      remove(op) {
        const t = target();
        if (!t) return;
        const next = neighbour(t.id);
        if (state.openId) {
          ctx.stash();
          state.openId = '';
        }
        toast(store.act(op, [t.id]));
        state.cursorId = next;
        ui.render();
        ui.focusKeys();
      },
      toggleStar() {
        const t = target();
        if (t) toast(store.act(t.starred ? 'unstar' : 'star', [t.id]));
      },
      act(op, id) {
        toast(store.act(op, [id]));
      },
      markUnread() {
        const t = target();
        if (!t) return;
        toast(store.act('unread', [t.id]));
        ctx.closeReader();
      },
    };
  }

  // Reply, Reply all and Forward; sending lands the reply in its conversation.
  function composeActs(ctx, ui) {
    const { state, store } = ctx;
    return {
      reply(mode) {
        if (!state.openId) {
          if (!state.cursorId) return;
          ctx.openCursor();
        }
        const t = store.find(state.openId);
        const last = t.messages[t.messages.length - 1];
        state.draft = F.makeDraft(mode, Object.assign({ subject: t.subject }, last), store.ME.email);
        ui.composer.open(state.draft);
        ui.render();
        ui.reader.toEnd();
        ui.composer.focus();
      },
      discard() {
        state.draft = null;
        ui.render();
        ui.focusKeys();
      },
      send(done) {
        state.sending = true;
        setTimeout(() => {
          state.sending = false;
          done();
          if (!state.draft) return;
          store.send(state.draft, state.openId);
          state.draft = null;
          const t = store.find(state.openId);
          if (t) state.expanded.set(t.messages[t.messages.length - 1], true);
          ui.toast.show('Message sent');
          ui.render();
          ui.reader.toEnd();
          ui.focusKeys();
        }, window.Isla.reduced() ? 0 : 700);
      },
    };
  }

  // The boxes and Gmail's search over all mail (empty goes back to the list before it).
  function listActs(ctx, ui) {
    const { state } = ctx;
    const leave = () => {
      if (state.openId) ctx.stash();
      state.openId = '';
      state.cursorId = '';
    };
    return {
      goBox(box, category) {
        state.beforeSearch = null;
        state.query = '';
        leave();
        state.box = box;
        state.category = category || '';
        ui.render();
      },
      search(query) {
        const q = query.trim();
        if (!q) {
          const back = state.beforeSearch || { box: 'inbox', category: 'primary' };
          state.beforeSearch = null;
          state.query = '';
          Object.assign(state, back);
        } else {
          if (!state.beforeSearch) state.beforeSearch = { box: state.box, category: state.category };
          leave();
          state.query = q;
        }
        ui.render();
      },
    };
  }

  // `ui` is the view's { render(), toast, reader, composer, focusKeys }.
  function mailState(store, ui) {
    const state = {
      box: 'inbox', category: 'primary', query: '', beforeSearch: null,
      cursorId: '', openId: '', draft: null, sending: false, kept: {},
      expanded: new WeakMap(), goPending: false,
    };
    const ctx = { state, store, threads: () => store.list(state) };
    // Keeps the open conversation's unsent draft for when it opens again.
    ctx.stash = () => {
      if (state.draft && state.openId) state.kept[state.openId] = state.draft;
      state.draft = null;
    };
    return Object.assign(ctx, readActs(ctx, ui), triageActs(ctx, ui), composeActs(ctx, ui), listActs(ctx, ui));
  }

  window.IslaParts.mailState = mailState;
})();
