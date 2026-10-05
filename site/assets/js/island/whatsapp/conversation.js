// WhatsApp's open conversation: a header with recent chats, the message thread and compose.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;
  const wa = window.IslaParts.wa;

  // isla.js draws the chat list toggle as an outline SVG, not a font glyph.
  const SIDEBAR_ICON =
    '<svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="3.5" y="5" width="17" height="14" rx="3.5"/><path d="M9.5 5v14"/></svg>';

  // One bubble; `media` holds picture factories, four at most in a grid.
  function message(m) {
    const media = m.media
      ? h('span', 'wa-media wa-media-' + Math.min(m.media.length, 4), m.media.slice(0, 4).map((make, i) => {
          const cell = h('span', 'wa-media-cell', make());
          if (i === 3 && m.media.length > 4) cell.append(h('span', 'wa-media-more', '+' + (m.media.length - 4)));
          return cell;
        }))
      : null;
    return h('div', 'wa-msg ' + (m.out ? 'out' : 'in') + (m.media ? ' has-media' : ''), [
      m.from ? h('b', 'wa-from', m.from) : null,
      media,
      m.text ? h('span', 'wa-text', m.text) : null,
      h('span', 'wa-meta', [m.time, m.out ? glyph('check_all', 'wa-read') : null]),
    ]);
  }

  // The header's toggle and the four most recent other chats.
  function renderHeader(ctx, parts) {
    const { chats, state } = ctx;
    const c = chats[state.current];
    parts.headAvatar.replaceChildren(wa.avatar(c, 40));
    parts.headName.textContent = c.name;
    parts.headSub.textContent = c.sub || '';
    const total = chats.reduce((n, o, i) => n + (i !== state.current && !o.muted ? o.unread || 0 : 0), 0);
    parts.toggleBadge.textContent = state.folded && total ? String(total) : '';
    parts.toggleBadge.hidden = !(state.folded && total);
    const label = state.folded ? 'Show chat list (Ctrl+B)' : 'Hide chat list (Ctrl+B)';
    parts.toggle.setAttribute('aria-label', label);
    parts.toggle.title = label;
    parts.toggle.setAttribute('aria-pressed', state.folded ? 'true' : 'false');
    parts.recents.replaceChildren(
      ...chats
        .map((o, i) => [o, i])
        .filter(([, i]) => i !== state.current)
        .slice(0, 4)
        .map(([o, i]) => wa.button('wa-recent', [wa.avatar(o, 32), wa.badge(o)], o.name + (o.unread ? `, ${o.unread} unread` : ''), () => ctx.api.openChat(i)))
    );
  }

  // `ctx` is the view's shared context: { d, chats, state, api }.
  wa.conversation = (ctx) => {
    const toggleBadge = h('span', 'wa-badge wa-toggle-badge');
    const sidebar = h('span', 'wa-sidebar-icon');
    sidebar.innerHTML = SIDEBAR_ICON;
    const toggle = wa.button('wa-toggle', [sidebar, toggleBadge], '', () => ctx.api.fold(!ctx.state.folded));
    const parts = { toggle, toggleBadge, headAvatar: h('span', 'wa-head-avatar'), headName: h('b'), headSub: h('span'), recents: h('div', 'wa-recents') };
    const head = h('header', 'wa-chead', [
      toggle,
      parts.headAvatar,
      h('span', 'wa-who', [parts.headName, parts.headSub]),
      parts.recents,
      h('span', 'wa-actions', [
        h('span', 'wa-call', [glyph('video'), glyph('chevron_down', 'wa-call-more')]),
        glyph('magnify'),
        glyph('dots'),
      ]),
    ]);
    const thread = h('div', 'wa-thread');
    // With `onAttach`, the + opens the island's file picker (files/PickerTray).
    let attach = glyph('plus');
    if (ctx.d.onAttach) {
      attach = wa.button('wa-attach', glyph('plus'), 'Attach files', () => ctx.d.onAttach());
      attach.setAttribute('aria-expanded', 'false');
    }
    const compose = h('div', 'wa-compose', [
      h('span', 'wa-input', [attach, glyph('emoticon'), h('span', null, 'Type a message')]),
      h('span', 'wa-mic', glyph('microphone')),
    ]);
    return {
      el: h('section', 'wa-chat', [head, thread, compose]),
      toggle,
      attach,
      renderHeader: () => renderHeader(ctx, parts),
      renderThread: () => {
        const c = ctx.chats[ctx.state.current];
        thread.replaceChildren(h('span', 'wa-day', 'Today'), ...(c.thread || []).map(message));
        thread.scrollTop = thread.scrollHeight;
      },
    };
  };
})();
