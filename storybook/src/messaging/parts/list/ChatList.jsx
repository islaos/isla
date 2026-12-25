// The chat list card's parts: the head (title, actions, search), the filter chips and the rows with arrow key navigation and right click.
import { CircleButton } from '../../../kit/buttons/CircleButton.jsx';
import { FocusRing, StateFills, bare } from '../../../kit/core/Layers.jsx';
import { usePressable } from '../../../kit/core/use-press.js';
import { SearchField } from '../../../kit/fields/TextField.jsx';
import { Badge } from '../../../kit/identity/Badge.jsx';
import { ChatRow } from './ChatRow.jsx';

// `title`, `actions` ([{glyph, label, onPress, badge}]), `search` and
// `onSearch`; layout.css's 34 px circles beside the title, the search
// field under it.
export function ListHead({
  title,
  detail,
  actions = [],
  search,
  onSearch,
  placeholder = 'Search or start a chat',
  onSearchKey,
}) {
  return (
    <div style={{ display: 'grid', gridTemplateColumns: 'minmax(0, 1fr)', gap: 10, padding: '14px 12px 8px 16px' }}>
      <div style={{ display: 'flex', alignItems: 'center', gap: 6, minHeight: 34 }}>
        <div style={{ flex: 1, minWidth: 0 }}>
          <h2 style={{ margin: 0, fontSize: 20, fontWeight: 700, lineHeight: '26px', color: 'var(--isla-ink)' }}>
            {title}
          </h2>
          {detail ? <div style={{ fontSize: 12, color: 'var(--isla-inkDim)' }}>{detail}</div> : null}
        </div>
        {actions.map((a) => (
          <CircleButton
            key={a.label}
            glyph={a.glyph}
            label={a.label}
            size={34}
            variant={a.variant ?? 'default'}
            badge={a.badge}
            onPress={a.onPress}
          />
        ))}
      </div>
      {onSearch !== undefined ? (
        <SearchField
          value={search ?? ''}
          onChange={onSearch ?? (() => {})}
          placeholder={placeholder}
          label={placeholder}
          clearable
          onKeyDown={onSearchKey}
        />
      ) : null}
    </div>
  );
}

function Chip({ text, count, on, onPress }) {
  const { handlers, look } = usePressable({ disabled: !onPress }, 'capsule');
  return (
    <button
      type="button"
      role="tab"
      aria-selected={on}
      onClick={onPress}
      {...handlers}
      style={{
        ...bare,
        flex: 'none',
        display: 'inline-flex',
        alignItems: 'center',
        gap: 6,
        height: 30,
        padding: '0 12px',
        borderRadius: 15,
        background: on ? 'var(--isla-accentTint)' : 'var(--isla-fill)',
        color: on ? 'var(--isla-accent)' : 'var(--isla-inkDim)',
        fontSize: 13,
        fontWeight: 600,
        transform: `scale(${look.scale})`,
        transition: 'background-color 140ms, color 140ms',
      }}
    >
      <StateFills hover={on ? 0 : look.hover} press={look.press} radius={15} />
      <FocusRing level={look.focus} radius={15} />
      <span style={{ position: 'relative' }}>{text}</span>
      {count ? <Badge count={count} size="sm" ring="transparent" tone={on ? 'accent' : 'neutral'} /> : null}
    </button>
  );
}

// `chips` ([{id, text, count}]), the `value` and `onPick(id)`.
// The chips scroll sideways when they outgrow the card, the last 28 px
// fading (Telegram's folder tabs do the same).
export function Chips({ chips, value, onPick, label = 'Filter chats' }) {
  return (
    <div
      role="tablist"
      data-scrollbar="none"
      aria-label={label}
      style={{
        display: 'flex',
        gap: 6,
        padding: '0 12px 8px 14px',
        flexWrap: 'nowrap',
        overflowX: 'auto',
        maskImage: 'linear-gradient(to right, #000 calc(100% - 28px), transparent)',
      }}
    >
      {chips.map((c) => (
        <Chip
          key={c.id}
          text={c.text}
          count={c.count}
          on={value === c.id}
          onPress={onPick ? () => onPick(c.id) : undefined}
        />
      ))}
    </div>
  );
}

// Arrow keys walk the rows (Home and End jump), Enter opens through the
// button's own click.
function walk(e) {
  const rows = [...e.currentTarget.querySelectorAll('[data-row]')];
  const i = rows.indexOf(document.activeElement);
  const to = { ArrowDown: i + 1, ArrowUp: i - 1, Home: 0, End: rows.length - 1 }[e.key];
  if (to == null || !rows.length) return;
  e.preventDefault();
  rows[Math.max(0, Math.min(rows.length - 1, to))].focus();
}

// `chats`, `selected` id, `typing` ({chat, who}), `onOpen(id)`,
// `onMenu(e, id)`, `menuFor` the id whose menu is open (it keeps the
// hover fill), `label`.
export function ChatList({
  chats,
  selected,
  typing,
  onOpen,
  onMenu,
  label = 'Chats',
  typingText = (who) => `${who} is typing…`,
}) {
  const stop = selected && chats.some((c) => c.id === selected) ? selected : chats[0]?.id;
  return (
    <div
      role="list"
      aria-label={label}
      onKeyDown={walk}
      style={{ display: 'grid', gridTemplateColumns: 'minmax(0, 1fr)', gap: 2, padding: '0 6px 8px' }}
    >
      {chats.map((c) => (
        <div role="listitem" key={c.id}>
          <ChatRow
            chat={c}
            selected={c.id === selected}
            focusable={c.id === stop}
            typing={typing?.chat === c.id ? typingText(typing.who, c) : null}
            onPress={onOpen ? () => onOpen(c.id) : undefined}
            onMenu={onMenu ? (e) => onMenu(e, c.id) : undefined}
          />
        </div>
      ))}
    </div>
  );
}
