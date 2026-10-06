// The reply field of a notification card: Enter sends, Shift+Enter breaks the line, Esc cancels; Sending, Sent, Not sent.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;
  const LABELS = { sending: 'Sending', sent: 'Sent', failed: 'Not sent' };
  const LINE = 17; // px, one line of the 13 px text
  const MAX_LINES = 4;
  const LINGER = 700; // ms the check shows before the card closes

  // ReplyField.qml at k 1: one line 36 tall (radius 18), the text 13 at 14
  // in, growing to four lines, the status 12 bold and a 26 px send button 5
  // from the right that spins while sending, checks once sent and offers
  // Try again after a failure (the text stays, so Enter tries again).
  // `o`: { placeholder, onSend(text) -> Promise<boolean>, onSent(),
  // onCancel(), onResize() }.
  function replyField(o) {
    const input = h('textarea', 'i-reply-input');
    input.rows = 1;
    input.placeholder = o.placeholder || 'Reply';
    input.setAttribute('aria-label', input.placeholder);
    const label = h('span', 'i-reply-status');
    label.setAttribute('aria-live', 'polite');
    const send = h('button', 'i-reply-send');
    send.type = 'button';
    const el = h('div', 'i-reply', [input, label, send]);
    let status = 'editing';
    let attempt = 0;
    let lines = 1;

    const ready = () => input.value.trim() !== '' && status !== 'sending' && status !== 'sent';
    function paint() {
      const failed = status === 'failed';
      el.dataset.status = status;
      label.textContent = LABELS[status] || '';
      send.setAttribute('aria-label', failed ? 'Try again' : 'Send reply');
      send.title = failed ? 'Try again' : 'Send reply';
      send.replaceChildren(status === 'sending' ? h('span', 'i-reply-spin') : glyph(failed ? 'refresh' : status === 'sent' ? 'check' : 'send'));
      send.classList.toggle('is-on', ready() || status === 'sent');
      send.disabled = !(ready() || status !== 'editing');
      input.readOnly = status === 'sending' || status === 'sent';
    }
    // Grows with the text up to MAX_LINES, then scrolls; tells the card.
    function grow() {
      input.style.height = LINE + 'px';
      const next = Math.max(1, Math.min(MAX_LINES, Math.round(input.scrollHeight / LINE)));
      input.style.height = next * LINE + 'px';
      if (next !== lines) {
        lines = next;
        if (o.onResize) o.onResize();
      }
    }
    function submit() {
      if (!ready()) return;
      const mine = ++attempt;
      status = 'sending';
      paint();
      Promise.resolve()
        .then(() => o.onSend(input.value))
        .then((ok) => ok !== false, () => false)
        .then((ok) => {
          if (mine !== attempt) return;
          status = ok ? 'sent' : 'failed';
          paint();
          if (ok) setTimeout(() => mine === attempt && o.onSent && o.onSent(), LINGER);
        });
    }

    input.addEventListener('input', () => {
      if (status === 'failed') status = 'editing';
      grow();
      paint();
    });
    input.addEventListener('keydown', (e) => {
      const enter = e.key === 'Enter' && !e.shiftKey;
      if (e.key === 'Escape' && o.onCancel) o.onCancel();
      else if (enter) submit();
      else return;
      e.preventDefault();
      e.stopPropagation();
    });
    send.addEventListener('click', (e) => {
      e.stopPropagation();
      submit();
    });
    el.addEventListener('click', (e) => e.stopPropagation());
    paint();

    return {
      el,
      focus: () => input.focus({ preventScroll: true }),
      // Forgets a reply still in flight and empties the field.
      clear() {
        attempt++;
        status = 'editing';
        input.value = '';
        grow();
        paint();
      },
    };
  }

  window.IslaParts.replyField = replyField;
})();
