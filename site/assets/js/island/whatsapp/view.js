// The WhatsApp panel the pill grows into: chat list, conversation and switcher, with Ctrl+B and Ctrl+K.
(function () {
  'use strict';

  const { Views, h, rv } = window.Isla;
  const wa = window.IslaParts.wa;

  // Ctrl+B and Ctrl+K while the focus is inside the panel, as in the shell.
  function panelKeys(el, ctx) {
    el.addEventListener('keydown', (e) => {
      if (!(e.ctrlKey || e.metaKey) || e.altKey || e.shiftKey) return;
      const k = e.key.toLowerCase();
      if (k === 'b') {
        e.preventDefault();
        ctx.api.fold(!ctx.state.folded);
      } else if (k === 'k') {
        e.preventDefault();
        if (ctx.state.sheet) ctx.api.closeSwitcher(true);
        else ctx.api.openSwitcher(true);
      }
    });
  }

  // The switcher half of the view's API.
  function switcherApi(ctx, el, sheet, conversation) {
    const { state } = ctx;
    return {
      openSwitcher(focus) {
        state.sheet = true;
        state.query = '';
        state.active = 0;
        sheet.input.value = '';
        el.classList.add('has-sheet');
        sheet.render();
        if (focus) sheet.input.focus({ preventScroll: true });
        ctx.emit('switcher', { open: true });
      },
      closeSwitcher(focus) {
        if (!state.sheet) return;
        state.sheet = false;
        el.classList.remove('has-sheet');
        if (focus) conversation.toggle.focus({ preventScroll: true });
        ctx.emit('switcher', { open: false });
      },
      // Types into the switcher one letter at a time (the scripted demo).
      type(text) {
        sheet.input.value = text;
        state.query = text;
        state.active = 0;
        sheet.render();
      },
    };
  }

  // whatsapp/WhatsAppView.qml: the pill itself grows into a 900 by 620
  // panel (radius 28) holding WhatsApp Web, inset 10 px, restyled by
  // whatsapp/isla.css and isla.js: the chat list is a rounded card that
  // folds away (Ctrl+B), the conversation header then carries the four
  // most recent other chats, and Ctrl+K opens a switcher sheet.
  Views.whatsapp = (d) => {
    const chats = d.chats || [];
    const state = { current: d.current || 0, folded: !!d.folded, sheet: false, query: '', active: 0, matches: [] };
    const emit = (type, detail) => d.onEvent && d.onEvent(Object.assign({ type }, detail));
    const ctx = { d, chats, state, emit, api: null };
    const list = wa.chatList(ctx);
    const conversation = wa.conversation(ctx);
    const sheet = wa.switcher(ctx);
    const el = h('div', 'i-view-inner i-wa', rv(h('div', 'wa-page', [list.el, conversation.el, sheet.el]), 60, '0.97'));
    panelKeys(el, ctx);

    const api = {
      el,
      w: 900,
      h: d.h || 620,
      radius: 28,
      // Adds a message to the open chat; `media` holds picture factories.
      send(msg) {
        const c = chats[state.current];
        c.thread = (c.thread || []).concat(Object.assign({ out: true }, msg));
        conversation.renderThread();
      },
      setAttaching(on) {
        if (d.onAttach) conversation.attach.setAttribute('aria-expanded', on ? 'true' : 'false');
      },
      get folded() {
        return state.folded;
      },
      get switcher() {
        return state.sheet;
      },
      get current() {
        return chats[state.current];
      },
      fold(on) {
        state.folded = on;
        el.classList.toggle('is-folded', on);
        conversation.renderHeader();
        emit('fold', { folded: on });
      },
      openChat(i) {
        state.current = i;
        chats[i].unread = 0;
        if (state.sheet) api.closeSwitcher();
        list.render();
        conversation.renderHeader();
        conversation.renderThread();
        emit('chat', { chat: chats[i] });
      },
    };
    Object.assign(api, switcherApi(ctx, el, sheet, conversation));
    ctx.api = api;
    el.classList.toggle('is-folded', state.folded);
    list.render();
    conversation.renderHeader();
    conversation.renderThread();
    return api;
  };
})();
