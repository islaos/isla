// A conversation's messages in either form: runs grouped by sender, day dividers, quotes resolved, the typing row, the hover toolbar, arrow key walking and the reply an Interactive story gets back.
import { bubbleSpec } from '../chat-spec.js';
import { BubbleMessage, FlatMessage } from './Message.jsx';
import { TypingBubble, TypingLine } from './Typing.jsx';

// Day dividers: a capsule on the sheet for bubbles, a rule for flat rows.
function Day({ text, flat }) {
  if (flat) {
    return (
      <div
        role="separator"
        aria-label={text}
        style={{ display: 'flex', alignItems: 'center', gap: 10, padding: '12px 20px 4px' }}
      >
        <span style={{ flex: 1, height: 1, background: 'var(--isla-line)' }} />
        <span
          style={{
            fontSize: 12,
            fontWeight: 700,
            color: 'var(--isla-inkDim)',
            padding: '3px 10px',
            borderRadius: 11,
            boxShadow: 'inset 0 0 0 1px var(--isla-line)',
          }}
        >
          {text}
        </span>
        <span style={{ flex: 1, height: 1, background: 'var(--isla-line)' }} />
      </div>
    );
  }
  return (
    <div role="separator" aria-label={text} style={{ display: 'flex', justifyContent: 'center', padding: '8px 0 4px' }}>
      <span
        style={{
          fontSize: 12,
          fontWeight: 600,
          color: 'var(--isla-inkDim)',
          padding: '4px 12px',
          borderRadius: 12,
          background: 'var(--isla-raised)',
        }}
      >
        {text}
      </span>
    </div>
  );
}

// The reply an Interactive story gets: the other side types 0.9 s after
// my last message and answers 1.7 s later, all from story time.
export function echoOf(list, echo, time) {
  const last = list[list.length - 1];
  if (!echo || !last || last.from !== 'me' || last.at == null) return { typing: false, message: null };
  const t = time - last.at;
  if (t < 0.9) return { typing: false, message: null };
  if (t < 2.6) return { typing: true, message: null };
  return {
    typing: false,
    message: { id: `echo-${last.id}`, from: echo.who, text: echo.text, time: last.time, at: last.at + 2.6 },
  };
}

function walk(e) {
  const rows = [...e.currentTarget.querySelectorAll('[data-msg]')];
  const i = rows.indexOf(document.activeElement);
  const to = { ArrowDown: i + 1, ArrowUp: i - 1, End: rows.length - 1 }[e.key];
  if (to == null || i < 0) return;
  e.preventDefault();
  rows[Math.max(0, Math.min(rows.length - 1, to))].focus();
}

function messageKeys(m, act, options) {
  if (!act.menu) return {};
  const menu = (e) => act.menu(e, 'message', m.id);
  return {
    onContextMenu: menu,
    onPointerEnter: () => act.hover(m.id),
    onFocus: () => act.hover(m.id),
    onKeyDown: (e) => {
      if (e.key === 'ContextMenu' || (e.shiftKey && e.key === 'F10')) return menu(e);
      if (e.target !== e.currentTarget) return;
      if (e.key === 'r') return (e.preventDefault(), act.reply(m.id));
      if (e.key === 't' && options.thread) return (e.preventDefault(), act.patch({ thread: m.id }));
    },
  };
}

function barOf(m, act, options) {
  if (!act.menu) return {};
  return {
    onReact: (e) => act.react(m.id, e),
    onReply: () => act.reply(m.id),
    onThread: options.thread ? () => act.patch({ thread: m.id }) : undefined,
    onMore: (e) => act.menu(e, 'message', m.id),
  };
}

// `list` the messages; `flat` the form; `nameOf(from)` a display name;
// `group` shows senders on bubbles; `round` Discord's avatars; `tagOf`
// a sender's tag (APP, BOT); `typing` who types; `echo` {who, text};
// `state` for hover; `act`; `options` {thread}; `time`.
export function Thread({
  list,
  flat = false,
  nameOf = (x) => x,
  group = false,
  round = false,
  tagOf,
  typing,
  echo,
  state: st,
  act = {},
  options = {},
  time,
  mentionOf,
}) {
  const back = echoOf(list, echo, time);
  const shown = back.message ? [...list, back.message] : list;
  const who = typing ?? (back.typing ? echo.who : null);
  const quoteOf = (m) => {
    const q = m.reply && shown.find((x) => x.id === m.reply);
    return q ? { who: q.from === 'me' ? 'You' : nameOf(q.from), text: q.text ?? 'Attachment' } : null;
  };
  return (
    <div
      onPointerLeave={act.hover ? () => act.hover(null) : undefined}
      style={{
        height: '100%',
        display: 'flex',
        flexDirection: 'column-reverse',
        overflowY: 'auto',
        overflowX: 'hidden',
      }}
    >
      <div
        role="log"
        aria-label="Messages"
        onKeyDown={walk}
        style={{
          display: 'flex',
          flexDirection: 'column',
          gap: flat ? 0 : bubbleSpec.gap,
          padding: flat ? '12px 0 10px' : '16px 22px 12px',
        }}
      >
        {shown.map((m, i) => {
          const prev = shown[i - 1];
          const next = shown[i + 1];
          const first = !prev || prev.from !== m.from || Boolean(m.day);
          const last = !next || next.from !== m.from || Boolean(next.day);
          const common = {
            m,
            quote: quoteOf(m),
            hovered: st.hover === m.id,
            bar: barOf(m, act, options),
            keys: messageKeys(m, act, options),
            focusable: i === shown.length - 1,
            time,
            onToggle: act.react ? (e) => act.react(m.id, e) : undefined,
          };
          return (
            <div key={m.id} style={{ marginTop: !flat && first && i > 0 ? bubbleSpec.groupGap - bubbleSpec.gap : 0 }}>
              {m.day ? <Day text={m.day} flat={flat} /> : null}
              {flat ? (
                <FlatMessage
                  {...common}
                  sender={m.from === 'me' ? nameOf('me') : nameOf(m.from)}
                  tag={tagOf?.(m.from)}
                  first={first}
                  round={round}
                  mentioned={mentionOf?.(m)}
                  onThread={act.patch ? () => act.patch({ thread: m.id }) : undefined}
                />
              ) : (
                <BubbleMessage
                  {...common}
                  own={m.from === 'me'}
                  sender={group && first ? nameOf(m.from) : undefined}
                  last={last}
                  avatar={group && m.from !== 'me' ? (last ? nameOf(m.from) : null) : undefined}
                />
              )}
            </div>
          );
        })}
        {who ? (
          <div style={{ marginTop: 8, paddingLeft: group && !flat ? 36 : 0 }}>
            {flat ? <TypingLine time={time} who={who} /> : <TypingBubble time={time} who={who} />}
          </div>
        ) : null}
      </div>
    </div>
  );
}
