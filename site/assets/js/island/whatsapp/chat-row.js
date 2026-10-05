// WhatsApp's small pieces: avatars, unread badges, buttons and the chat row both lists use.
(function () {
  'use strict';

  const { h } = window.Isla;

  const avatar = (chat, size) => {
    const a = h('span', 'wa-avatar', chat.initials);
    a.style.setProperty('--tone', chat.tone);
    a.style.setProperty('--size', size + 'px');
    a.setAttribute('aria-hidden', 'true');
    return a;
  };
  const badge = (chat) => (chat.unread ? h('span', 'wa-badge' + (chat.muted ? ' is-muted' : ''), String(chat.unread)) : null);
  const button = (cls, children, label, run) => {
    const b = h('button', cls, children);
    b.type = 'button';
    if (label) b.setAttribute('aria-label', label);
    b.addEventListener('click', (e) => {
      e.stopPropagation();
      run();
    });
    return b;
  };
  const chatRow = (chat, i, cls) =>
    h(cls || 'span', 'wa-row', [
      avatar(chat, 48),
      h('span', 'wa-row-text', [
        h('span', 'wa-row-top', [h('b', null, chat.name), h('span', 'wa-time' + (chat.unread && !chat.muted ? ' is-unread' : ''), chat.time)]),
        h('span', 'wa-row-bottom', [h('span', 'wa-preview', chat.preview), badge(chat)]),
      ]),
    ]);

  window.IslaParts.wa = { avatar, badge, button, chatRow };
})();
