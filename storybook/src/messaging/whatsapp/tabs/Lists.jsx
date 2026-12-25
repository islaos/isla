// The Status tab's list (my status, recent, viewed) and the Calls tab's log.
import { Avatar } from '../../../kit/identity/Avatar.jsx';
import { Glyph } from '../../../pill/content/bits.jsx';
import { chatOf } from '../../parts/chat-model.js';
import { rowSpec as s } from '../../parts/chat-spec.js';
import { chatGlyphs as g } from '../../parts/glyphs.js';
import { me } from '../../parts/people.js';
import { Caption, Ringed, Row, line } from './Row.jsx';

// The Status tab's list: my status first, then recent, then viewed.
export function StatusList({ state: st, act }) {
  const open = (id) =>
    act.patch
      ? () =>
          act.patch((cur, at) => ({
            watching: { id, at },
            statuses: cur.statuses.map((x) => (x.id === id ? { ...x, seen: true, seenBefore: x.seen } : x)),
          }))
      : undefined;
  const row = (x) => (
    <Row
      key={x.id}
      id={x.id}
      selected={st.watching?.id === x.id}
      label={`${x.name}, ${x.updates.length} updates${x.seen ? ', viewed' : ''}`}
      lead={<Ringed name={x.name} count={x.updates.length} seen={x.seen} />}
      title={x.name}
      sub={x.time}
      onPress={open(x.id)}
    />
  );
  // The open one keeps its place until the viewer closes, so focus stays.
  const viewed = (x) => x.seen && !(st.watching?.id === x.id && !x.seenBefore);
  const fresh = st.statuses.filter((x) => !viewed(x));
  const seen = st.statuses.filter(viewed);
  const mine = (
    <span style={{ position: 'relative', display: 'inline-flex', flex: 'none' }}>
      <Avatar name={me} size={s.avatar} ring="var(--isla-raised)" />
      <span
        style={{
          position: 'absolute',
          right: -2,
          bottom: -2,
          width: 20,
          height: 20,
          borderRadius: 10,
          background: 'var(--isla-accent)',
          boxShadow: '0 0 0 2px var(--isla-raised)',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
        }}
      >
        <Glyph code={g.plus} size={14} color="var(--isla-inkOnAccent)" />
      </span>
    </span>
  );
  return (
    <div style={{ padding: '0 6px' }}>
      <Row
        id="mine"
        lead={mine}
        title="My status"
        sub="Tap to add a status update"
        label="Add a status update"
        onPress={act.tip ? () => act.tip('The camera opens to post an update', g.camera) : undefined}
      />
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
  const call = (c) =>
    act.patch
      ? () => act.patch((cur, at) => ({ call: { chat: c.chat, kind: c.kind, at, camera: c.kind === 'video' } }))
      : undefined;
  return (
    <div style={{ padding: '0 6px' }}>
      <Caption>Recent</Caption>
      {st.calls.map((c) => {
        const who = chatOf(st, c.chat)?.name ?? c.chat;
        const d = dirLook[c.dir];
        const sub = (
          <>
            <Glyph code={d.glyph} size={14} color={d.color} />
            <span style={line}>
              {c.when}
              {c.length ? `, ${c.length}` : ''}
            </span>
          </>
        );
        const trail = <Glyph code={c.kind === 'video' ? g.video : g.phone} size={20} color="var(--isla-inkDim)" />;
        return (
          <Row
            key={c.id}
            id={c.id}
            lead={<Avatar name={who} size={s.avatar} ring="var(--isla-raised)" />}
            title={
              <span style={{ color: c.dir === 'missed' ? 'var(--isla-danger)' : 'inherit' }}>
                {who}
                {c.count ? ` (${c.count})` : ''}
              </span>
            }
            sub={sub}
            trail={trail}
            label={`${d.text} ${c.kind} call, ${who}, ${c.when}. Call back`}
            onPress={call(c)}
          />
        );
      })}
    </div>
  );
}
