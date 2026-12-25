// Slack's left side in the island: Isla's workspace rail, Slack's 56 px tab rail, and the sidebar card with the workspace header, quick links, folding sections and the live huddle bar.
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { bare } from '../../kit/core/Layers.jsx';
import { RowPlaceholder } from '../../kit/feedback/Spinner.jsx';
import { Avatar } from '../../kit/identity/Avatar.jsx';
import { Badge } from '../../kit/identity/Badge.jsx';
import { Glyph } from '../../pill/content/bits.jsx';
import { me } from '../parts/people.js';
import { Rail } from '../parts/frame/Rail.jsx';
import { chatGlyphs as g } from '../parts/glyphs.js';
import { NavList, NavRow } from '../parts/list/NavRow.jsx';
import { slackSections, slackWorkspaces } from './slack-data.js';

export function WorkspaceRail({ history, time, state, act }) {
  const add = (
    <CircleButton
      glyph={g.plus}
      label="Add a workspace"
      size={34}
      variant="quiet"
      onPress={act.tip ? () => act.tip('Sign in to another workspace', g.plus) : undefined}
    />
  );
  return (
    <Rail
      items={slackWorkspaces}
      pick={(s) => s.workspace}
      history={history}
      time={time}
      state={state}
      size={34}
      shape="square"
      label="Workspaces"
      onPick={act.patch ? (id) => act.patch({ workspace: id }) : undefined}
      footer={<div style={{ paddingBottom: 12 }}>{add}</div>}
    />
  );
}

const tabs = [
  { id: 'home', text: 'Home', glyph: g.home },
  { id: 'dms', text: 'DMs', glyph: g.messageOutline },
  { id: 'activity', text: 'Activity', glyph: g.bell, badge: 3 },
  { id: 'later', text: 'Later', glyph: g.bookmark },
  { id: 'more', text: 'More', glyph: g.dots },
];

// Slack's own tab rail, kept at 56 (slack-final SPEC, decision 1): a 36
// tile per tab with its label under it, my face at the bottom.
export function TabRail({ state: st, act }) {
  return (
    <nav
      aria-label="Slack"
      style={{ height: '100%', display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 10, paddingTop: 8 }}
    >
      {tabs.map((t) => {
        const on = st.tab === t.id;
        return (
          <button
            key={t.id}
            type="button"
            aria-current={on || undefined}
            aria-label={t.badge ? `${t.text}, ${t.badge} new` : t.text}
            onClick={act.patch ? () => act.patch({ tab: t.id }) : undefined}
            style={{ ...bare, display: 'grid', justifyItems: 'center', gap: 3, cursor: 'pointer' }}
          >
            <span
              style={{
                position: 'relative',
                width: 36,
                height: 36,
                borderRadius: 12,
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                background: on ? 'var(--isla-fillPress)' : 'transparent',
              }}
            >
              <Glyph code={t.glyph} size={20} color={on ? 'var(--isla-ink)' : 'var(--isla-inkDim)'} />
              {t.badge ? (
                <span style={{ position: 'absolute', top: -4, right: -6 }}>
                  <Badge count={t.badge} size="sm" tone="danger" ring="var(--isla-sheet)" />
                </span>
              ) : null}
            </span>
            <span style={{ fontSize: 10.5, fontWeight: 700, color: on ? 'var(--isla-ink)' : 'var(--isla-inkDim)' }}>
              {t.text}
            </span>
          </button>
        );
      })}
      <span style={{ flex: 1 }} />
      <span style={{ paddingBottom: 12 }}>
        <Avatar name={me} size={32} shape="square" presence="online" />
      </span>
    </nav>
  );
}

// slack-final's huddle bar: a success tint strip at the sidebar's foot
// with who talks, the timer from story time, mute and leave.
function HuddleBar({ state: st, act, time }) {
  const call = st.call;
  const s = Math.max(0, time - call.at);
  const room = st.chats.find((c) => c.id === call.chat)?.name ?? call.chat;
  const flip = act.patch ? () => act.patch({ call: { ...call, muted: !call.muted } }) : undefined;
  return (
    <div
      role="region"
      aria-label="Huddle"
      style={{
        margin: 8,
        padding: '10px 10px 10px 12px',
        borderRadius: 16,
        background: 'var(--isla-successTint)',
        display: 'flex',
        alignItems: 'center',
        gap: 10,
      }}
    >
      <Glyph code={g.headphones} size={18} color="var(--isla-success)" />
      <span style={{ flex: 1, minWidth: 0, display: 'grid' }}>
        <span
          style={{
            fontSize: 13,
            fontWeight: 700,
            color: 'var(--isla-ink)',
            overflow: 'hidden',
            textOverflow: 'ellipsis',
            whiteSpace: 'nowrap',
          }}
        >
          Huddle in #{room}
        </span>
        <span style={{ fontSize: 12, color: 'var(--isla-inkDim)', fontVariantNumeric: 'tabular-nums' }}>
          3 people · {Math.floor(s / 60)}:{String(Math.floor(s % 60)).padStart(2, '0')}
        </span>
      </span>
      <CircleButton
        glyph={call.muted ? g.microphoneOff : g.microphone}
        label={call.muted ? 'Unmute' : 'Mute'}
        size={30}
        variant={call.muted ? 'solid' : 'default'}
        onPress={flip}
      />
      <CircleButton
        glyph={g.phoneHangup}
        label="Leave huddle"
        size={30}
        variant="on"
        style={{ background: 'var(--isla-danger)' }}
        onPress={act.patch ? () => act.patch({ call: null }) : undefined}
      />
    </div>
  );
}

function Loading() {
  return (
    <div role="status" aria-label="Loading channels" style={{ display: 'grid', gap: 4, padding: '8px 10px' }}>
      {[0, 1, 2, 3, 4, 5, 6, 7].map((i) => (
        <RowPlaceholder key={i} lead={20} lines={[0.3 + ((i * 7) % 5) / 10]} height={32} />
      ))}
    </div>
  );
}

const quick = [
  { id: 'q-threads', name: 'Threads', glyph: g.thread },
  { id: 'q-huddles', name: 'Huddles', glyph: g.headphones },
  { id: 'q-drafts', name: 'Drafts and sent', glyph: g.send },
];

export function Sidebar({ state: st, act, time }) {
  const ws = slackWorkspaces.find((w) => w.id === st.workspace) ?? slackWorkspaces[0];
  const groups = slackSections.map((s) => ({ ...s, rows: st.chats.filter((c) => c.section === s.id) }));
  const fold = act.patch ? (id) => act.patch({ navFolded: { ...st.navFolded, [id]: !st.navFolded[id] } }) : undefined;
  return (
    <div
      style={{
        height: '100%',
        display: 'flex',
        flexDirection: 'column',
        borderRadius: 22,
        background: 'var(--isla-raised)',
        overflow: 'hidden',
      }}
    >
      <div style={{ display: 'flex', alignItems: 'center', gap: 6, height: 52, padding: '0 10px 0 16px' }}>
        <span
          style={{
            flex: 1,
            minWidth: 0,
            fontSize: 18,
            fontWeight: 700,
            color: 'var(--isla-ink)',
            whiteSpace: 'nowrap',
            overflow: 'hidden',
            textOverflow: 'ellipsis',
          }}
        >
          {ws.name}
        </span>
        <CircleButton glyph={g.pencil} label="New message" size={34} onPress={act.switcher?.open} />
      </div>
      <div style={{ flex: 1, minHeight: 0, overflowY: 'auto' }}>
        {st.loading ? (
          <Loading />
        ) : (
          <>
            <div style={{ padding: '0 8px' }}>
              {quick.map((q) => (
                <NavRow
                  key={q.id}
                  chat={q}
                  onPress={act.tip ? () => act.tip(`${q.name} opens in the main view`, q.glyph) : undefined}
                />
              ))}
            </div>
            <NavList
              label="Channels and messages"
              groups={groups}
              folded={st.navFolded}
              selected={st.chat}
              onOpen={act.openChat}
              onFold={fold}
              onMenu={act.menu ? (e, id) => act.menu(e, 'chat', id) : undefined}
            />
          </>
        )}
      </div>
      {st.call ? <HuddleBar state={st} act={act} time={time} /> : null}
    </div>
  );
}
