// The Telegram panel the pill grows into (Super+T): Telegram Web A as Isla restyles it, with folders, chats and a composer.
(function () {
  'use strict';

  const { Views, h } = window.Isla;
  const { frame, button, clock, keepFocus } = window.IslaParts.webPage;
  const tg = window.IslaParts.tg;

  function actions(render, focusField) {
    const { state } = tg;
    return {
      openChat(id) {
        tg.open(id);
        render();
      },
      folder(id) {
        state.folder = id;
        render();
      },
      search(q) {
        state.query = q;
        render();
      },
      send(text) {
        tg.add(state.current, { out: true, time: clock(), text, fresh: true });
        render();
        focusField();
      },
      toggleMute() {
        const c = tg.chat(state.current);
        c.muted = !c.muted;
        render();
      },
    };
  }

  // apps/telegram/TelegramView.qml: 960 by 660 on a 1440p monitor (radius
  // 28), the page inset 10 (4 at the top), restyled by apps/telegram/web/css:
  // the chat list a raised card (radius 22, 6 px gap), the chat on the
  // sheet with no wallpaper, outgoing bubbles in the accent mixed into the
  // sheet, rounded fields. Ctrl+= / Ctrl+- / Ctrl+0 zoom it.
  Views.telegram = (d) => {
    const ctx = { api: null };
    const list = tg.list(ctx);
    const compose = tg.composer(ctx);
    const slots = { head: h('header'), thread: h('div', 'tg-thread') };
    const mute = button('tg-channel-bar', '', 'Mute channel', () => ctx.api.toggleMute());
    const middle = h('section', 'tg-middle', [slots.head, slots.thread, compose.el, mute]);
    const page = h('div', 'tg-page', [list.el, middle]);
    page.setAttribute('role', 'application');
    page.setAttribute('aria-label', 'Telegram');

    const draw = () => {
      const c = tg.chat(tg.state.current);
      list.render();
      const head = tg.header(c);
      slots.head.replaceWith(head);
      slots.head = head;
      slots.thread.replaceChildren(...tg.thread(c));
      slots.thread.scrollTop = slots.thread.scrollHeight;
      // A channel takes no messages: its bar mutes or unmutes it instead.
      const channel = c.kind === 'channel';
      compose.el.hidden = channel;
      mute.hidden = !channel;
      mute.textContent = c.muted ? 'Unmute' : 'Mute';
      mute.setAttribute('aria-pressed', c.muted ? 'true' : 'false');
    };
    const render = () => keepFocus(page, draw);
    ctx.api = actions(render, () => compose.input.focus({ preventScroll: true }));

    const view = frame([960, 660], page, 'i-tg');
    // Lands on a sample's chat: { chat }.
    view.reveal = (target) => {
      if (target) tg.open(target.chat);
      render();
      if (!compose.el.hidden) compose.input.focus({ preventScroll: true });
    };
    view.refresh = () => render();
    tg.open(d.open ? d.open.chat : tg.state.current);
    render();
    return view;
  };
})();
