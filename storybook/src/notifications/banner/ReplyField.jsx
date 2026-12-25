// The banner's reply field: one line on the fill, the caret in the accent, a status word while it sends, and one round button that sends, shows it went, or tries again.
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { Spinner } from '../../kit/feedback/Spinner.jsx';

// ReplyField.qml:14, 71-74, 150-178: 36 tall, radius 18, fill (fillHover
// with focus), a 1 px danger border when it failed, the text 13, the
// status 12 bold (danger when it failed), and the send glyph turning to a
// check once sent or reload once failed. The 28 px button is proposed so
// the send target is a real button and not just the Enter key.
const words = { sending: 'Sending', sent: 'Sent', failed: 'Not sent' };

// `value`, `status` (editing, sending, sent, failed), `to` (who it goes
// to, for the placeholder), `onChange`, `onSend`, `onCancel`, `focus`.
export function ReplyField({ value = '', status = 'editing', to, onChange, onSend, onCancel, focus = false }) {
  const busy = status === 'sending' || status === 'sent';
  const failed = status === 'failed';
  const keys = (e) => {
    if (e.key === 'Enter' && value.trim()) (e.preventDefault(), onSend?.());
    if (e.key === 'Escape') (e.preventDefault(), e.stopPropagation(), onCancel?.());
  };
  const glyph = { sent: glyphs.check, failed: glyphs.reload }[status] ?? glyphs.send;
  return (
    <div
      style={{
        position: 'relative',
        height: 36,
        borderRadius: 18,
        background: focus && !busy ? 'var(--isla-fillHover)' : 'var(--isla-fill)',
        boxShadow: failed ? 'inset 0 0 0 1px var(--isla-danger)' : undefined,
        display: 'flex',
        alignItems: 'center',
        gap: 8,
        padding: '0 4px 0 14px',
        boxSizing: 'border-box',
      }}
    >
      <input
        aria-label={`Reply to ${to}`}
        placeholder={`Reply to ${to}`}
        value={value}
        readOnly={busy || !onChange}
        autoFocus={focus}
        onChange={(e) => onChange?.(e.target.value)}
        onKeyDown={keys}
        style={{
          flex: 1,
          minWidth: 0,
          height: '100%',
          border: 0,
          outline: 'none',
          background: 'transparent',
          color: busy ? 'var(--isla-inkDim)' : 'var(--isla-ink)',
          caretColor: 'var(--isla-accent)',
          font: 'inherit',
          fontSize: 13,
        }}
      />
      {words[status] ? (
        <span
          role="status"
          style={{
            flex: 'none',
            display: 'flex',
            alignItems: 'center',
            gap: 6,
            fontSize: 12,
            fontWeight: 700,
            color: failed ? 'var(--isla-danger)' : 'var(--isla-inkDim)',
          }}
        >
          {status === 'sending' ? <Spinner size={12} /> : null}
          {words[status]}
        </span>
      ) : null}
      <CircleButton
        glyph={glyph}
        label={failed ? 'Try again' : status === 'sent' ? 'Sent' : 'Send reply'}
        size={28}
        variant={status === 'sent' ? 'toggled' : value.trim() || failed ? 'on' : 'dim'}
        disabled={busy || (!value.trim() && !failed)}
        onPress={onSend}
      />
    </div>
  );
}
