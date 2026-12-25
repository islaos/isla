// The compact sidebar row Slack and Discord share: a channel glyph or a small face, the name bold while unread, a mention badge, a muted dim; and the folding section header above a group of them.
import { FocusRing, StateFills, bare } from '../../../kit/core/Layers.jsx';
import { mergeHandlers, usePressable } from '../../../kit/core/use-press.js';
import { Avatar } from '../../../kit/identity/Avatar.jsx';
import { Badge } from '../../../kit/identity/Badge.jsx';
import { Glyph } from '../../../pill/content/bits.jsx';
import { chatGlyphs as g } from '../glyphs.js';

// slack-final SPEC sidebar rows: 32 high, radius 10, a 20 lead (proposed
// for Discord too, whose own rows are 34 on radius 4).
export const navSpec = { height: 32, radius: 10, lead: 20, text: 14, padX: 10, gap: 10, section: 28 };

const line = { flex: 1, minWidth: 0, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' };

// `chat` {id, name, glyph, face, presence, unread, mentions, muted};
// `selected`, `focusable`, `onPress`, `onMenu`; `trailing` a node before
// the marks (a voice channel's count).
export function NavRow({ chat, selected, focusable, forced, onPress, onMenu, trailing }) {
  const { handlers, look } = usePressable({ forced }, 'row');
  const lit = Boolean(chat.unread || chat.mentions) && !chat.muted;
  const keys = { onKeyDown: (e) => (e.key === 'ContextMenu' || (e.shiftKey && e.key === 'F10')) && onMenu?.(e) };
  const ink = selected || lit ? 'var(--isla-ink)' : chat.muted ? 'var(--isla-inkFaint)' : 'var(--isla-inkDim)';
  return (
    <button
      type="button"
      data-row={chat.id}
      tabIndex={focusable ? 0 : -1}
      aria-current={selected || undefined}
      aria-label={`${chat.name}${chat.mentions ? `, ${chat.mentions} mentions` : lit ? ', unread' : ''}${chat.muted ? ', muted' : ''}`}
      onClick={onPress}
      onContextMenu={onMenu}
      {...mergeHandlers(handlers, keys)}
      style={{
        ...bare,
        boxSizing: 'border-box',
        display: 'flex',
        alignItems: 'center',
        gap: navSpec.gap,
        width: '100%',
        height: navSpec.height,
        padding: `0 8px 0 ${navSpec.padX}px`,
        borderRadius: navSpec.radius,
        background: selected ? 'var(--isla-selected)' : 'transparent',
        transform: `scale(${look.scale})`,
        textAlign: 'left',
        cursor: onPress ? 'pointer' : 'default',
      }}
    >
      <StateFills hover={selected ? 0 : look.hover} press={look.press} radius={navSpec.radius} />
      <FocusRing level={look.focus} radius={navSpec.radius} offset={-2} />
      {chat.face ? (
        <Avatar
          name={chat.name}
          size={navSpec.lead}
          presence={chat.presence}
          ring={selected ? 'var(--isla-selected)' : 'var(--isla-raised)'}
        />
      ) : (
        <Glyph
          code={chat.glyph ?? g.pound}
          size={18}
          color={ink}
          style={{ width: navSpec.lead, textAlign: 'center' }}
        />
      )}
      <span style={{ ...line, fontSize: navSpec.text, fontWeight: lit || selected ? 700 : 500, color: ink }}>
        {chat.name}
      </span>
      {trailing}
      {chat.muted ? <Glyph code={g.bellOff} size={14} color="var(--isla-inkFaint)" /> : null}
      {chat.mentions ? (
        <Badge count={chat.mentions} size="sm" tone="danger" ring="transparent" label={`${chat.mentions} mentions`} />
      ) : null}
    </button>
  );
}

// A folding header: `title`, `folded`, `onToggle`, `action` ({glyph,
// label, onPress}); `children` the rows, hidden while folded except the
// selected or unread ones, as Slack keeps them.
export function NavSection({ title, folded, onToggle, action, caps = false }) {
  return (
    <div
      style={{ display: 'flex', alignItems: 'center', height: navSpec.section, padding: '0 6px 0 4px', marginTop: 8 }}
    >
      <button
        type="button"
        aria-expanded={!folded}
        onClick={onToggle}
        style={{
          ...bare,
          display: 'flex',
          alignItems: 'center',
          gap: 4,
          flex: 1,
          minWidth: 0,
          height: '100%',
          padding: '0 6px',
          borderRadius: 8,
          cursor: onToggle ? 'pointer' : 'default',
          color: 'var(--isla-inkDim)',
          fontSize: caps ? 11.5 : 13,
          fontWeight: 700,
          letterSpacing: caps ? 0.4 : 0,
          textTransform: caps ? 'uppercase' : 'none',
        }}
      >
        <Glyph
          code={g.chevronDown}
          size={14}
          color="var(--isla-inkDim)"
          style={{
            transform: folded ? 'rotate(-90deg)' : 'none',
            transition: 'transform 160ms cubic-bezier(0.215, 0.61, 0.355, 1)',
          }}
        />
        <span style={{ ...line, textAlign: 'left' }}>{title}</span>
      </button>
      {action ? (
        <button
          type="button"
          aria-label={action.label}
          onClick={action.onPress}
          style={{
            ...bare,
            width: 24,
            height: 24,
            borderRadius: 8,
            display: 'inline-flex',
            alignItems: 'center',
            justifyContent: 'center',
            cursor: 'pointer',
          }}
        >
          <Glyph code={action.glyph} size={16} color="var(--isla-inkDim)" />
        </button>
      ) : null}
    </div>
  );
}

// Rows under sections with roving focus: `groups` [{id, title, rows,
// action}], `folded` {id: bool}, `selected`, `onOpen(id)`, `onMenu(e,
// id)`, `onFold(id)`, `extra(row)` a node under a row.
export function NavList({ groups, folded = {}, selected, onOpen, onMenu, onFold, extra, caps, label }) {
  const all = groups.flatMap((s) => s.rows);
  const stop = all.some((r) => r.id === selected) ? selected : all[0]?.id;
  const walk = (e) => {
    const rows = [...e.currentTarget.querySelectorAll('[data-row]')];
    const i = rows.indexOf(document.activeElement);
    const to = { ArrowDown: i + 1, ArrowUp: i - 1, Home: 0, End: rows.length - 1 }[e.key];
    if (to == null || i < 0) return;
    e.preventDefault();
    rows[Math.max(0, Math.min(rows.length - 1, to))].focus();
  };
  return (
    <nav
      aria-label={label}
      onKeyDown={walk}
      style={{ display: 'grid', gridTemplateColumns: 'minmax(0, 1fr)', padding: '0 8px 10px' }}
    >
      {groups.map((s) => (
        <div key={s.id} role="group" aria-label={s.title}>
          {s.title ? (
            <NavSection
              title={s.title}
              caps={caps}
              folded={folded[s.id]}
              onToggle={onFold ? () => onFold(s.id) : undefined}
              action={s.action}
            />
          ) : null}
          {s.rows
            .filter((r) => !folded[s.id] || r.id === selected || r.unread || r.mentions)
            .map((r) => (
              <div key={r.id}>
                <NavRow
                  chat={r}
                  selected={r.id === selected}
                  focusable={r.id === stop}
                  onPress={onOpen ? () => onOpen(r.id) : undefined}
                  onMenu={onMenu ? (e) => onMenu(e, r.id) : undefined}
                />
                {extra?.(r)}
              </div>
            ))}
        </div>
      ))}
    </nav>
  );
}
