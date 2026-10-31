// Mail's reader (Reader.qml): the action bar, the subject with its chips, the messages (older ones folded), Reply, Reply all and Forward.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;
  const K = window.IslaParts.appKit;
  const F = window.IslaParts.mailFormat;

  // ActionBar.qml: Back, Archive, Delete, Spam, Mark unread, Star; Reply, Reply all, Forward.
  function actionBar(ctx, t) {
    const a = (g, label, onClick, lit) => K.circle({ glyph: g, label, size: 34, glyphSize: 17, dim: !lit, lit, onClick });
    return h('div', 'mr-bar', [
      h('span', 'mr-group', [
        a('back', 'Back to the list (U)', () => ctx.closeReader()),
        h('i', 'mr-sep'),
        a('archive', 'Archive (E)', () => ctx.remove('archive')),
        a('delete_outline', 'Delete (#)', () => ctx.remove('trash')),
        a('spam', 'Report spam (!)', () => ctx.remove('spam')),
        a('email_unread', 'Mark as unread (Shift+U)', () => ctx.markUnread()),
        a(t.starred ? 'star' : 'star_outline', t.starred ? 'Remove star (S)' : 'Add star (S)', () => ctx.toggleStar(), t.starred),
      ]),
      h('span', 'mr-group', [
        a('reply', 'Reply (R)', () => ctx.reply('reply')),
        a('reply_all', 'Reply all (A)', () => ctx.reply('replyAll')),
        a('share', 'Forward (F)', () => ctx.reply('forward')),
      ]),
    ]);
  }

  // ReaderHead.qml: the subject, then Important and the labels as chips, and the count.
  function readerHead(t) {
    const chips = (t.important ? ['Important'] : []).concat(t.labels || []);
    const many = t.messages.length > 1;
    const row = chips.map((c, i) => h('span', 'mr-chip' + (i === 0 && t.important ? ' is-important' : ''), c));
    if (many) row.push(h('span', 'mr-count', t.messages.length + ' messages'));
    return h('div', 'mr-head', [h('h3', 'mr-subject', t.subject || '(no subject)'), row.length ? h('div', 'mr-chips', row) : null]);
  }

  // Attachments.qml: a card per file, its kind's glyph, name and size.
  function attachments(files) {
    if (!(files || []).length) return null;
    return h('div', 'mr-files', files.map((f) => h('span', 'mr-file', [
      glyph(/\.pdf$/i.test(f.name) ? 'f_pdf' : 'file_outline', 'mr-file-glyph'),
      h('span', 'mr-file-text', [h('b', null, f.name), h('span', null, F.size(f.size))]),
    ])));
  }

  function detailsOf(m, now) {
    const details = h('div', 'mr-details');
    details.hidden = true;
    const rows = [['From', F.full(m.from)], ['To', (m.to || []).map(F.full).join(', ')], ['Cc', (m.cc || []).map(F.full).join(', ')], ['Date', F.messageDate(m.date, now)]];
    for (const [k, v] of rows.filter((r) => r[1])) details.append(h('span', 'mr-dk', k), h('span', 'mr-dv', v));
    const more = K.circle({ glyph: 'chevron_down', label: 'Show details', size: 22, glyphSize: 13, dim: true, onClick: () => {
      details.hidden = !details.hidden;
      more.title = details.hidden ? 'Show details' : 'Hide details';
      more.setAttribute('aria-label', more.title);
      more.classList.toggle('is-turned', !details.hidden);
    } });
    return { details, more };
  }

  // MessageItem.qml + MessageHead.qml: collapsed, sender and snippet; open,
  // "to ..." with the details a click away, then the plain text body.
  function messageItem(ctx, m, open, now, files) {
    const line = h('span', 'mr-line', [h('b', null, F.name(m.from)), h('span', 'mr-meta', open ? m.from.email : m.text.replace(/\s+/g, ' '))]);
    const head = h('button', 'mr-mhead', [K.avatar(F.name(m.from), open ? 34 : 28), line, h('span', 'mr-date', F.messageDate(m.date, now))]);
    head.type = 'button';
    head.setAttribute('aria-expanded', String(open));
    head.addEventListener('click', () => ctx.toggleMessage(m));
    if (!open) return h('article', 'mr-message', head);
    const d = detailsOf(m, now);
    const to = F.recipients((m.to || []).concat(m.cc || [])) || 'undisclosed recipients';
    return h('article', 'mr-message is-open', [
      head,
      h('div', 'mr-to', [h('span', null, 'to ' + to), d.more]),
      d.details,
      h('div', 'mr-body', m.text),
      attachments(files),
    ]);
  }

  function readerPane(ctx) {
    const bar = h('div', 'mr-bar-slot');
    const scroll = h('div', 'mr-scroll');
    const dock = h('div', 'mr-dock');
    const el = h('section', 'mr-reader', [bar, scroll, dock]);
    el.setAttribute('aria-label', 'Conversation');

    function render() {
      const { state } = ctx;
      const t = state.openId ? ctx.store.find(state.openId) : null;
      if (!t) {
        bar.replaceChildren();
        scroll.replaceChildren();
        dock.replaceChildren();
        return;
      }
      const now = new Date();
      const pills = h('div', 'mr-replies', [
        K.pill({ glyph: 'reply', text: 'Reply', key: 'R', onClick: () => ctx.reply('reply') }),
        K.pill({ glyph: 'reply_all', text: 'Reply all', key: 'A', onClick: () => ctx.reply('replyAll') }),
        K.pill({ glyph: 'share', text: 'Forward', key: 'F', onClick: () => ctx.reply('forward') }),
      ]);
      pills.hidden = !!state.draft;
      const items = t.messages.map((m, i) => messageItem(ctx, m, !!state.expanded.get(m), now, i === 0 ? t.attachments : null));
      bar.replaceChildren(actionBar(ctx, t));
      scroll.replaceChildren(readerHead(t), h('div', 'mr-messages', items), pills);
      if (!state.draft) dock.replaceChildren();
      else if (dock.firstChild !== ctx.composer.el) dock.replaceChildren(ctx.composer.el);
    }
    // A new draft: the conversation's end shows above the composer.
    const toEnd = () => { scroll.scrollTop = scroll.scrollHeight; };
    const toTop = () => { scroll.scrollTop = 0; };
    return { el, render, toEnd, toTop };
  }

  window.IslaParts.mailReader = readerPane;
})();
