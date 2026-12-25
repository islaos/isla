// The composer the four apps share: the reply or edit strip, attach, the field, emoji and a send button that turns into the microphone when empty; a boxed form with a tool row for Slack and Discord.
import { useState } from 'react';
import { CircleButton } from '../../../kit/buttons/CircleButton.jsx';
import { bare } from '../../../kit/core/Layers.jsx';
import { Glyph } from '../../../pill/content/bits.jsx';
import { composerSpec as s } from '../chat-spec.js';
import { chatGlyphs as g } from '../glyphs.js';
import { ReplyQuote } from './Media.jsx';

function Strip({ quote, editing, onCancel }) {
  if (!quote && !editing) return null;
  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: 8, padding: '0 4px 8px' }}>
      <Glyph code={editing ? g.pencil : g.reply} size={18} color="var(--isla-accent)" />
      <div style={{ flex: 1, minWidth: 0 }}>
        {editing ? (
          <ReplyQuote who="Editing" text={editing} compact />
        ) : (
          <ReplyQuote who={`Replying to ${quote.who}`} text={quote.text} compact />
        )}
      </div>
      <CircleButton
        glyph={g.close}
        label={editing ? 'Cancel edit' : 'Cancel reply'}
        size={28}
        variant="quiet"
        onPress={onCancel}
      />
    </div>
  );
}

function Field({ draft, placeholder, onDraft, onSend, onCancel, layered, autoFocus }) {
  const [focused, setFocused] = useState(false);
  return (
    <input
      value={draft}
      readOnly={!onDraft}
      placeholder={placeholder}
      aria-label={placeholder}
      autoFocus={autoFocus}
      onFocus={() => setFocused(true)}
      onBlur={() => setFocused(false)}
      onChange={(e) => onDraft?.(e.target.value)}
      onKeyDown={(e) => {
        if (e.key === 'Enter' && !e.shiftKey) (e.preventDefault(), onSend?.());
        // Esc closes the reply or edit strip only; the app-level Esc must not also fire.
        if (e.key === 'Escape' && onCancel && layered) (e.preventDefault(), e.stopPropagation(), onCancel());
      }}
      style={{
        ...bare,
        cursor: 'text',
        flex: 1,
        minWidth: 0,
        height: s.height,
        padding: '0 16px',
        borderRadius: s.radius,
        background: 'var(--isla-chip)',
        color: 'var(--isla-ink)',
        fontSize: s.text,
        caretColor: 'var(--isla-accent)',
        boxShadow: focused ? '0 0 0 2px var(--isla-accent)' : 'none',
        transition: 'box-shadow 120ms',
      }}
    />
  );
}

// `draft`, `placeholder`, `quote` ({who, text}) or `editing` (the text),
// `onDraft`, `onSend`, `onCancel`, `voice` (a microphone when empty,
// WhatsApp and Telegram), `boxed` (Slack and Discord's box with tools).
export function Composer({
  draft = '',
  placeholder = 'Type a message',
  quote,
  editing,
  onDraft,
  onSend,
  onCancel,
  onAttach,
  onEmoji,
  voice = true,
  boxed = false,
  autoFocus,
}) {
  const ready = draft.trim().length > 0;
  const field = (
    <Field
      draft={draft}
      placeholder={placeholder}
      onDraft={onDraft}
      onSend={onSend}
      onCancel={onCancel}
      layered={Boolean(quote || editing)}
      autoFocus={autoFocus}
    />
  );
  const sendButton =
    ready || !voice ? (
      <CircleButton
        glyph={g.send}
        label="Send"
        size={s.button}
        variant={ready ? 'on' : 'dim'}
        disabled={!ready}
        onPress={onSend}
      />
    ) : (
      <CircleButton
        glyph={g.microphone}
        label="Record a voice note"
        size={s.button}
        variant="quiet"
        onPress={onAttach}
      />
    );
  if (boxed) {
    return (
      <div style={{ padding: '0 16px 14px' }}>
        <Strip quote={quote} editing={editing} onCancel={onCancel} />
        <div style={{ borderRadius: 18, background: 'var(--isla-chip)', padding: 4 }}>
          <div style={{ display: 'flex' }}>{field}</div>
          <div style={{ display: 'flex', alignItems: 'center', gap: 2, padding: '2px 4px 2px' }}>
            <CircleButton glyph={g.plus} label="Attach" size={30} variant="quiet" onPress={onAttach} />
            <CircleButton glyph={g.smile} label="Emoji" size={30} variant="quiet" onPress={onEmoji} />
            <CircleButton glyph={g.at} label="Mention someone" size={30} variant="quiet" onPress={onEmoji} />
            <span style={{ flex: 1 }} />
            <span style={{ fontSize: 11.5, color: 'var(--isla-inkFaint)', marginRight: 8 }}>
              {ready ? 'Enter to send · Shift Enter for a new line' : ''}
            </span>
            {sendButton}
          </div>
        </div>
      </div>
    );
  }
  return (
    <div style={{ padding: '8px 14px 12px' }}>
      <Strip quote={quote} editing={editing} onCancel={onCancel} />
      <div style={{ display: 'flex', alignItems: 'center', gap: s.gap }}>
        <CircleButton glyph={g.plus} label="Attach" size={s.button} variant="quiet" onPress={onAttach} />
        <CircleButton glyph={g.smile} label="Emoji" size={s.button} variant="quiet" onPress={onEmoji} />
        {field}
        {sendButton}
      </div>
    </div>
  );
}
