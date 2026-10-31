// Isla's Mail app in the pill (MailView.qml): 1040 by 680, the boxes, the list and the reader with its composer, Gmail's keys and the toast.
(function () {
  'use strict';

  const { Views, h, rv } = window.Isla;
  const K = window.IslaParts.appKit;
  const store = window.IslaParts.mailStore;

  // MailFoot.qml: the account (or, after g, the boxes the next key opens) and the keys of what is on screen.
  const HINTS = {
    list: [[['J', 'K'], 'Move'], [['Enter'], 'Open'], [['E'], 'Archive'], [['S'], 'Star'], [['R'], 'Reply'], [['/'], 'Search'], [['Esc'], 'Close']],
    read: [[['J', 'K'], 'Next, previous'], [['E'], 'Archive'], [['#'], 'Delete'], [['R'], 'Reply'], [['A'], 'Reply all'], [['F'], 'Forward'], [['U'], 'Back']],
    compose: [[['Ctrl+Enter'], 'Send'], [['Esc'], 'Leave the draft']],
  };
  function renderFoot(foot, state) {
    const mode = state.draft ? 'compose' : state.openId ? 'read' : 'list';
    const who = state.goPending ? 'Go to: I Inbox, S Starred, T Sent, D Drafts, A All mail' : store.ME.email;
    foot.replaceChildren(
      h('span', 'mf-who' + (state.goPending ? ' is-go' : ''), who),
      h('span', 'mf-keys', HINTS[mode].map(([keys, text]) => K.keyHint(keys, text)))
    );
  }

  // MailKeys.qml: g then a box key.
  const GO = { i: 'inbox', s: 'starred', t: 'sent', d: 'drafts', a: 'all' };
  function keyActions(ctx, ui) {
    return {
      j: () => ctx.move(1), arrowdown: () => ctx.move(1), k: () => ctx.move(-1), arrowup: () => ctx.move(-1),
      enter: () => ctx.openCursor(), o: () => ctx.openCursor(), u: () => ctx.closeReader(), 'shift+u': () => ctx.markUnread(),
      e: () => ctx.remove('archive'), '#': () => ctx.remove('trash'), delete: () => ctx.remove('trash'), '!': () => ctx.remove('spam'),
      s: () => ctx.toggleStar(), r: () => ctx.reply('reply'), a: () => ctx.reply('replyAll'), f: () => ctx.reply('forward'),
      '/': () => ui.focusSearch(),
      z: () => { const act = ui.toast.live(); if (act) { ui.toast.hide(); act(); } },
      g: () => { ctx.state.goPending = true; ui.render(); setTimeout(() => { if (ctx.state.goPending) { ctx.state.goPending = false; ui.render(); } }, 1500); },
    };
  }

  // Esc closes the innermost thing: the draft (only while empty), the reader, the search, then the app.
  function back(ctx, ui, typingNow, emit) {
    const s = ctx.state;
    if (s.draft && !typingNow && !s.draft.text) return ctx.discard();
    if (typingNow) return ui.focusKeys();
    if (s.openId) return ctx.closeReader();
    if (s.beforeSearch) return ctx.search('');
    emit('close');
  }

  function bindKeys(el, ctx, ui, emit) {
    const actions = keyActions(ctx, ui);
    el.addEventListener('keydown', (e) => {
      const typingNow = K.typing(e);
      if (e.key === 'Escape') {
        e.preventDefault();
        e.stopPropagation();
        return back(ctx, ui, typingNow, emit);
      }
      if (typingNow || e.ctrlKey || e.metaKey || e.altKey) return;
      const key = e.key.toLowerCase();
      if (ctx.state.goPending) {
        ctx.state.goPending = false;
        if (GO[key]) ctx.goBox(GO[key], GO[key] === 'inbox' ? 'primary' : '');
        else ui.render();
        e.preventDefault();
        return;
      }
      const run = actions[(e.shiftKey && key === 'u' ? 'shift+' : '') + key];
      if (!run) return;
      e.preventDefault();
      e.stopPropagation();
      run();
    });
  }

  // `d.open`: { thread } to open a conversation; `d.onEvent`: open-app, close.
  Views.mail = (d) => {
    const emit = (type, detail) => d.onEvent && d.onEvent(Object.assign({ type }, detail));
    const ui = { toast: K.toast() };
    const ctx = window.IslaParts.mailState(store, ui);
    ctx.emit = emit;
    ui.composer = window.IslaParts.mailComposer(ctx);
    ctx.composer = ui.composer;
    const boxes = window.IslaParts.mailBoxes(ctx);
    const list = window.IslaParts.mailList(ctx);
    ui.reader = window.IslaParts.mailReader(ctx);
    const surface = h('div', 'mr-surface', ui.reader.el);
    const foot = h('footer', 'mf-foot');
    const body = h('div', 'mm-body', [boxes.el, list.el, surface]);
    const frame = rv(h('div', 'mm-frame', [body, foot]), 60, '0.97');
    const el = h('div', 'i-view-inner i-mail', [frame, ui.toast.el]);
    el.tabIndex = -1;
    el.setAttribute('role', 'application');
    el.setAttribute('aria-label', 'Mail');
    ui.focusKeys = () => el.focus({ preventScroll: true });
    ctx.focusKeys = ui.focusKeys;
    ui.focusSearch = () => list.focusSearch();
    ui.render = () => {
      el.classList.toggle('is-reading', !!ctx.state.openId);
      boxes.render();
      list.render();
      ui.reader.render();
      renderFoot(foot, ctx.state);
    };
    bindKeys(el, ctx, ui, emit);

    function reveal(target) {
      const t = target && store.find(target.thread);
      if (!t) return;
      if (!ctx.threads().some((x) => x.id === t.id)) ctx.goBox(t.box === 'inbox' ? 'inbox' : 'all', t.box === 'inbox' ? t.category : '');
      ctx.open(t.id);
    }
    const unwatch = store.watch(() => { if (el.isConnected) ui.render(); });
    ui.render();
    if (d.open) reveal(d.open);
    return { el, w: 1040, h: 680, radius: 28, reveal, refresh: ui.render, focus: ui.focusKeys, destroy: unwatch };
  };
})();
