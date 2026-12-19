// WhatsApp's other two tabs, which today's Isla hides with the nav rail: Status (the update rings and the viewer with its progress bars) and Calls (the log, missed in red, a press calls back), plus the tab bar that reaches them.
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { FocusRing, StateFills, bare } from '../../kit/core/Layers.jsx';
import { usePressable } from '../../kit/core/use-press.js';
import { Avatar } from '../../kit/identity/Avatar.jsx';
import { Badge } from '../../kit/identity/Badge.jsx';
import { Glyph } from '../../pill/content/bits.jsx';
import { chatOf } from '../parts/chat-model.js';
import { rowSpec as s } from '../parts/chat-spec.js';
import { chatGlyphs as g } from '../parts/glyphs.js';
import { me } from '../parts/people.js';
import { Picture } from '../parts/thread/Media.jsx';

// Tabs 52 high at the card's foot; a status update plays 5 s; the ring
// is 2.5 px with 10 degree gaps between updates (proposed).
export const tabSpec = { bar: 52, updateFor: 5, ring: 2.5, gapDeg: 10 };
export const waTabs = [
  { id: 'chats', text: 'Chats', glyph: g.messageOutline },
  { id: 'status', text: 'Status', glyph: g.recordCircle },
  { id: 'calls', text: 'Calls', glyph: g.phone },
];

const line = { minWidth: 0, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' };

function Tab({ tab, on, badge, onPress }) {
  const { handlers, look } = usePressable({ disabled: !onPress }, 'capsule');
  return (
    <button type="button" role="tab" aria-selected={on} aria-label={`${tab.text}${badge ? `, ${badge} unread` : ''}`} onClick={onPress} {...handlers} style={{ ...bare, position: 'relative', flex: 1, display: 'grid', justifyItems: 'center', gap: 2, padding: '6px 0', borderRadius: 14, transform: `scale(${look.scale})`, cursor: onPress ? 'pointer' : 'default' }}>
      <StateFills hover={look.hover} press={look.press} radius={14} />
      <FocusRing level={look.focus} radius={14} offset={-2} />
      <span style={{ position: 'relative', display: 'flex', width: 48, height: 24, borderRadius: 12, alignItems: 'center', justifyContent: 'center', background: on ? 'var(--isla-accentTint)' : 'transparent' }}>
        <Glyph code={tab.glyph} size={18} color={on ? 'var(--isla-accent)' : 'var(--isla-inkDim)'} />
        {badge ? <span style={{ position: 'absolute', top: -4, right: -2 }}><Badge count={badge} size="sm" ring="var(--isla-raised)" /></span> : null}
      </span>
      <span style={{ fontSize: 11, fontWeight: on ? 700 : 500, color: on ? 'var(--isla-ink)' : 'var(--isla-inkDim)' }}>{tab.text}</span>
    </button>
  );
}

// `value` the open tab; `badges` {id: count}; `onPick(id)`.
export function TabBar({ value = 'chats', badges = {}, onPick }) {
  return (
    <div role="tablist" aria-label="WhatsApp" style={{ display: 'flex', gap: 4, height: tabSpec.bar, padding: '0 8px 6px', boxSizing: 'border-box', borderTop: '1px solid var(--isla-line)', paddingTop: 4 }}>
      {waTabs.map((t) => <Tab key={t.id} tab={t} on={value === t.id} badge={badges[t.id]} onPress={onPick ? () => onPick(t.id) : undefined} />)}
    </div>
  );
}

// An avatar inside its status ring: one arc per update, accent while new,
// `line` once seen.
function Ringed({ name, count, seen, size = s.avatar }) {
  const step = 360 / count;
  const gap = count > 1 ? tabSpec.gapDeg : 0;
  const tone = seen ? 'var(--isla-inkFaint)' : 'var(--isla-accent)';
  const arcs = Array.from({ length: count }, (_, i) => `${tone} ${i * step + gap / 2}deg ${(i + 1) * step - gap / 2}deg, transparent ${(i + 1) * step - gap / 2}deg ${(i + 1) * step + gap / 2}deg`).join(', ');
  return (
    <span style={{ position: 'relative', display: 'inline-flex', flex: 'none', padding: 3, borderRadius: '50%' }}>
      <span aria-hidden="true" style={{ position: 'absolute', inset: 0, borderRadius: '50%', background: `conic-gradient(${arcs})`, WebkitMask: `radial-gradient(farthest-side, transparent calc(100% - ${tabSpec.ring}px), #000 calc(100% - ${tabSpec.ring}px))`, mask: `radial-gradient(farthest-side, transparent calc(100% - ${tabSpec.ring}px), #000 calc(100% - ${tabSpec.ring}px))` }} />
      <Avatar name={name} size={size - 6} ring="var(--isla-raised)" />
    </span>
  );
}

// A list row for the two tabs: `lead` node, `title`, `sub` node, `trail`.
function Row({ id, lead, title, sub, trail, selected, label, onPress }) {
  const { handlers, look } = usePressable({ disabled: !onPress }, 'row');
  return (
    <button type="button" data-row={id} aria-label={label} aria-current={selected || undefined} onClick={onPress} {...handlers} style={{ ...bare, boxSizing: 'border-box', display: 'flex', alignItems: 'center', gap: s.gap, width: '100%', height: s.height, padding: `0 ${s.padX}px`, borderRadius: s.radius, background: selected ? 'var(--isla-selected)' : 'transparent', transform: `scale(${look.scale})`, textAlign: 'left', cursor: onPress ? 'pointer' : 'default' }}>
      <StateFills hover={selected ? 0 : look.hover} press={look.press} radius={s.radius} />
      <FocusRing level={look.focus} radius={s.radius} offset={-2} />
      {lead}
      <span style={{ flex: 1, minWidth: 0, display: 'grid', gridTemplateColumns: 'minmax(0, 1fr)', gap: 3 }}>
        <span style={{ ...line, fontSize: s.title, fontWeight: 600, color: 'var(--isla-ink)' }}>{title}</span>
        <span style={{ ...line, display: 'flex', alignItems: 'center', gap: 4, fontSize: s.preview, color: 'var(--isla-inkDim)' }}>{sub}</span>
      </span>
      {trail}
    </button>
  );
}

const Caption = ({ children }) => <div style={{ padding: '12px 16px 4px', fontSize: 12, fontWeight: 700, letterSpacing: 0.4, textTransform: 'uppercase', color: 'var(--isla-inkFaint)' }}>{children}</div>;

// The Status tab's list: my status first, then recent, then viewed.
export function StatusList({ state: st, act }) {
  const open = (id) => (act.patch ? () => act.patch((cur, at) => ({ watching: { id, at }, statuses: cur.statuses.map((x) => (x.id === id ? { ...x, seen: true, seenBefore: x.seen } : x)) })) : undefined);
  const row = (x) => <Row key={x.id} id={x.id} selected={st.watching?.id === x.id} label={`${x.name}, ${x.updates.length} updates${x.seen ? ', viewed' : ''}`} lead={<Ringed name={x.name} count={x.updates.length} seen={x.seen} />} title={x.name} sub={x.time} onPress={open(x.id)} />;
  // The open one keeps its place until the viewer closes, so focus stays.
  const viewed = (x) => x.seen && !(st.watching?.id === x.id && !x.seenBefore);
  const fresh = st.statuses.filter((x) => !viewed(x));
  const seen = st.statuses.filter(viewed);
  const mine = (
    <span style={{ position: 'relative', display: 'inline-flex', flex: 'none' }}>
      <Avatar name={me} size={s.avatar} ring="var(--isla-raised)" />
      <span style={{ position: 'absolute', right: -2, bottom: -2, width: 20, height: 20, borderRadius: 10, background: 'var(--isla-accent)', boxShadow: '0 0 0 2px var(--isla-raised)', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
        <Glyph code={g.plus} size={14} color="var(--isla-inkOnAccent)" />
      </span>
    </span>
  );
  return (
    <div style={{ padding: '0 6px' }}>
      <Row id="mine" lead={mine} title="My status" sub="Tap to add a status update" label="Add a status update" onPress={act.tip ? () => act.tip('The camera opens to post an update', g.camera) : undefined} />
      {fresh.length ? <Caption>Recent updates</Caption> : null}
      {fresh.map(row)}
      {seen.length ? <Caption>Viewed updates</Caption> : null}
      {seen.map(row)}
    </div>
  );
}

const dirLook = {
  in: { glyph: 0xf0042, color: 'var(--isla-success)', text: 'Incoming' },
  out: { glyph: 0xf005c, color: 'var(--isla-success)', text: 'Outgoing' },
  missed: { glyph: 0xf0042, color: 'var(--isla-danger)', text: 'Missed' },
};

// The Calls tab: one row per call; a press calls back the same way.
export function CallsList({ state: st, act }) {
  const call = (c) => (act.patch ? () => act.patch((cur, at) => ({ call: { chat: c.chat, kind: c.kind, at, camera: c.kind === 'video' } })) : undefined);
  return (
    <div style={{ padding: '0 6px' }}>
      <Caption>Recent</Caption>
      {st.calls.map((c) => {
        const who = chatOf(st, c.chat)?.name ?? c.chat;
        const d = dirLook[c.dir];
        const sub = <><Glyph code={d.glyph} size={14} color={d.color} /><span style={line}>{c.when}{c.length ? `, ${c.length}` : ''}</span></>;
        const trail = <Glyph code={c.kind === 'video' ? g.video : g.phone} size={20} color="var(--isla-inkDim)" />;
        return <Row key={c.id} id={c.id} lead={<Avatar name={who} size={s.avatar} ring="var(--isla-raised)" />} title={<span style={{ color: c.dir === 'missed' ? 'var(--isla-danger)' : 'inherit' }}>{who}{c.count ? ` (${c.count})` : ''}</span>} sub={sub} trail={trail} label={`${d.text} ${c.kind} call, ${who}, ${c.when}. Call back`} onPress={call(c)} />;
      })}
    </div>
  );
}

// The viewer: progress bars on top (the open update fills over 5 s of
// story time), the author, the picture with its caption, a reply field.
export function StatusViewer({ state: st, time, act }) {
  const x = st.statuses.find((y) => y.id === st.watching.id);
  const played = Math.max(0, time - st.watching.at) / tabSpec.updateFor;
  const index = Math.min(x.updates.length - 1, Math.floor(played));
  const update = x.updates[index];
  return (
    <div role="dialog" aria-label={`${x.name}'s status`} style={{ position: 'relative', height: '100%', borderRadius: 22, overflow: 'hidden', background: 'var(--isla-raised)' }}>
      <div style={{ position: 'absolute', inset: 0 }}><Picture tone={update.tone} width="100%" height="100%" radius={0} label={update.caption} /></div>
      <div style={{ position: 'absolute', inset: '0 0 auto', padding: '12px 14px 28px', background: 'linear-gradient(var(--isla-scrim), transparent)' }}>
        <div style={{ display: 'flex', gap: 4 }}>
          {x.updates.map((u, i) => (
            <span key={i} style={{ flex: 1, height: 3, borderRadius: 2, background: 'var(--isla-line)', overflow: 'hidden' }}>
              <span style={{ display: 'block', height: '100%', background: 'var(--isla-ink)', transformOrigin: 'left', transform: `scaleX(${Math.min(1, Math.max(0, played - i))})` }} />
            </span>
          ))}
        </div>
        <div style={{ display: 'flex', alignItems: 'center', gap: 10, marginTop: 12 }}>
          <Avatar name={x.name} size={36} ring="transparent" />
          <span style={{ flex: 1, minWidth: 0 }}>
            <span style={{ ...line, display: 'block', fontSize: 14, fontWeight: 700, color: 'var(--isla-ink)' }}>{x.name}</span>
            <span style={{ fontSize: 12, color: 'var(--isla-inkDim)' }}>{x.time}</span>
          </span>
          <CircleButton glyph={g.close} label="Close (Esc)" size={34} variant="default" onPress={act.patch ? () => act.patch({ watching: null }) : undefined} />
        </div>
      </div>
      <div style={{ position: 'absolute', inset: 'auto 0 0', display: 'grid', justifyItems: 'center', gap: 14, padding: '40px 18px 16px', background: 'linear-gradient(transparent, var(--isla-scrim))' }}>
        <span style={{ maxWidth: '80%', padding: '6px 12px', borderRadius: 12, background: 'var(--isla-overlay)', fontSize: 15, fontWeight: 600, color: 'var(--isla-ink)', textAlign: 'center' }}>{update.caption}</span>
        <span style={{ justifySelf: 'stretch', display: 'flex', alignItems: 'center', gap: 8, height: 44, padding: '0 6px 0 16px', borderRadius: 22, background: 'var(--isla-overlay)', fontSize: 14, color: 'var(--isla-inkFaint)' }}>
          <input aria-label={`Reply to ${x.name}`} placeholder={`Reply to ${x.name.split(' ')[0]}…`} style={{ flex: 1, minWidth: 0, border: 0, background: 'transparent', font: 'inherit', color: 'var(--isla-ink)' }} />
          <Glyph code={g.smile} size={20} color="var(--isla-inkDim)" />
        </span>
      </div>
    </div>
  );
}
