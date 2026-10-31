// Mail's reply composer (Composer.qml): To, Cc and Bcc as chips, the subject, the plain text body, Send (Ctrl+Enter) and Discard.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;
  const K = window.IslaParts.appKit;
  const F = window.IslaParts.mailFormat;

  const TITLES = { reply: 'Reply', replyAll: 'Reply all', forward: 'Forward' };
  const GLYPHS = { reply: 'reply', replyAll: 'reply_all', forward: 'share' };

  // RecipientField.qml: "To" then a chip per person, an input for the next
  // address (Enter, comma or Tab adds it; Backspace on empty drops the last).
  function recipientField(ctx, label, key) {
    const chips = h('span', 'mc-chips');
    const input = h('input', 'mc-rinput');
    input.type = 'email';
    input.setAttribute('aria-label', label);
    const el = h('label', 'mc-field mc-recipients', [h('span', 'mc-label', label), chips, input]);
    const people = () => ctx.state.draft[key];
    function add() {
      const text = input.value.trim().replace(/,$/, '');
      if (!text) return true;
      if (!F.isAddress(text)) return false;
      people().push({ name: '', email: text });
      input.value = '';
      draw();
      return true;
    }
    function draw() {
      chips.replaceChildren(...people().map((p, i) => {
        const x = K.circle({ glyph: 'close', label: 'Remove ' + F.name(p), size: 18, glyphSize: 11, quiet: true, onClick: () => {
          people().splice(i, 1);
          draw();
          input.focus();
        } });
        return h('span', 'mc-chip', [K.avatar(F.name(p), 18), h('span', null, F.name(p)), x]);
      }));
    }
    input.addEventListener('keydown', (e) => {
      if ((e.key === 'Enter' && !(e.ctrlKey || e.metaKey)) || e.key === ',' || (e.key === 'Tab' && input.value.trim())) {
        if (add()) e.preventDefault();
      } else if (e.key === 'Backspace' && input.value === '' && people().length) {
        people().pop();
        draw();
      }
    });
    input.addEventListener('blur', add);
    return { el, input, draw, add };
  }

  function composer(ctx) {
    const title = h('b', 'mc-title');
    const mark = h('span', 'mc-mark');
    const copies = K.pill({ text: 'Cc and Bcc', small: true, ghost: true, onClick: () => { show(true); cc.input.focus(); } });
    const to = recipientField(ctx, 'To', 'to');
    const cc = recipientField(ctx, 'Cc', 'cc');
    const bcc = recipientField(ctx, 'Bcc', 'bcc');
    const subject = h('input', 'mc-subject');
    subject.setAttribute('aria-label', 'Subject');
    const body = h('textarea', 'mc-body');
    body.setAttribute('aria-label', 'Message');
    body.rows = 4;
    body.placeholder = 'Write your reply';
    const error = h('span', 'mc-error');
    const send = K.pill({ accent: true, glyph: 'send', text: 'Send', key: 'Ctrl+Enter', onClick: () => submit() });
    const discard = K.pill({ ghost: true, text: 'Discard', onClick: () => ctx.discard() });
    const el = h('div', 'mc-card', [
      h('div', 'mc-top', [h('span', 'mc-head', [mark, title]), copies]),
      to.el, cc.el, bcc.el,
      h('label', 'mc-field', [h('span', 'mc-label', 'Subject'), subject]),
      h('i', 'mc-line'),
      body,
      h('div', 'mc-send', [send, discard, error]),
    ]);
    el.setAttribute('role', 'form');
    el.setAttribute('aria-label', 'Reply');

    function show(on) {
      cc.el.hidden = bcc.el.hidden = !on;
      copies.hidden = on;
    }
    function busy(on) {
      send.disabled = discard.disabled = on;
      send.lastElementChild.previousSibling.textContent = on ? 'Sending' : 'Send';
      el.classList.toggle('is-sending', on);
    }
    // Composer.send(): someone to send it to, then the store.
    function submit() {
      const d = ctx.state.draft;
      if (!d || ctx.state.sending) return;
      [to, cc, bcc].forEach((f) => f.add());
      if (d.to.length + d.cc.length + d.bcc.length === 0) {
        error.replaceChildren(glyph('alert_circle'), h('span', null, 'Not sent. Add someone to send it to.'));
        to.input.focus();
        return;
      }
      error.replaceChildren();
      d.subject = subject.value;
      d.text = body.value;
      busy(true);
      ctx.send(() => busy(false));
    }
    el.addEventListener('keydown', (e) => {
      if (e.key === 'Enter' && (e.ctrlKey || e.metaKey)) {
        e.preventDefault();
        submit();
      }
    });
    subject.addEventListener('input', () => { ctx.state.draft.subject = subject.value; });
    body.addEventListener('input', () => { ctx.state.draft.text = body.value; });

    // A fresh draft into the card: the keyboard goes to To when empty, else the body.
    function open(d) {
      mark.replaceChildren(glyph(GLYPHS[d.mode] || 'reply'));
      title.textContent = TITLES[d.mode] || 'Reply';
      subject.value = d.subject;
      body.value = d.text || '';
      error.replaceChildren();
      busy(false);
      show(d.cc.length + d.bcc.length > 0);
      [to, cc, bcc].forEach((f) => f.draw());
    }
    function focus() {
      const d = ctx.state.draft;
      if (d && d.to.length + d.cc.length + d.bcc.length) body.focus({ preventScroll: true });
      else to.input.focus({ preventScroll: true });
    }
    return { el, open, focus, submit };
  }

  window.IslaParts.mailComposer = composer;
})();
