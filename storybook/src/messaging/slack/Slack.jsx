// Slack in the island: the workspace and tab rails, the sidebar card, the top search bar, the channel on the sheet with flat messages and the boxed composer, and the thread sheet sliding in at 400.
import { bare } from '../../kit/core/Layers.jsx';
import { EmptyState } from '../../kit/feedback/EmptyState.jsx';
import { changesOf } from '../../pill/motion/deck.js';
import { ease, fixedTweenAt } from '../../pill/motion/tween.js';
import { Glyph } from '../../pill/content/bits.jsx';
import { chatOf, messagesOf } from '../parts/chat-model.js';
import { panels } from '../parts/chat-spec.js';
import { Region } from '../parts/frame/Panel.jsx';
import { chatGlyphs as g } from '../parts/glyphs.js';
import { ThreadLoading } from '../parts/list/Placeholders.jsx';
import { Switcher } from '../parts/list/Switcher.jsx';
import { nameOf } from '../parts/people.js';
import { ChatHeader } from '../parts/thread/ChatHeader.jsx';
import { Composer } from '../parts/thread/Composer.jsx';
import { Thread } from '../parts/thread/Thread.jsx';
import { slackFlat } from './slack-data.js';
import { Sidebar, TabRail, WorkspaceRail } from './SlackSidebar.jsx';
import { ThreadSheet } from './SlackThread.jsx';

const P = panels.slack;

// The top bar (40): Slack's search as a field that opens the switcher.
function TopBar({ act, workspace }) {
  return (
    <div style={{ height: P.top, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
      <button
        type="button"
        onClick={act.switcher?.open}
        aria-keyshortcuts="Control+K"
        style={{
          ...bare,
          display: 'flex',
          alignItems: 'center',
          gap: 8,
          width: 520,
          height: 30,
          padding: '0 12px',
          borderRadius: 15,
          background: 'var(--isla-chip)',
          color: 'var(--isla-inkDim)',
          fontSize: 13,
          cursor: 'pointer',
        }}
      >
        <Glyph code={g.search} size={16} color="var(--isla-inkDim)" />
        <span style={{ flex: 1, textAlign: 'left' }}>Search {workspace}</span>
        <span
          style={{ fontSize: 11.5, padding: '1px 6px', borderRadius: 6, boxShadow: 'inset 0 0 0 1px var(--isla-line)' }}
        >
          Ctrl K
        </span>
      </button>
    </div>
  );
}

function Beginning({ chat }) {
  return (
    <EmptyState
      glyph={chat.glyph}
      title={`#${chat.name} starts here`}
      body={`${chat.topic}. Say hello, share a file, or start a huddle.`}
    />
  );
}

function Channel({ state: st, act, time }) {
  const chat = chatOf(st, st.chat);
  const list = messagesOf(st);
  const typing = st.typing?.chat === chat.id ? st.typing.who : null;
  const channel = chat.kind === 'channel';
  const huddle = act.patch
    ? () => act.patch((s, at) => ({ call: s.call ? null : { chat: s.chat, kind: 'huddle', at } }))
    : undefined;
  const actions = [
    {
      glyph: g.headphones,
      label: st.call ? 'Leave the huddle' : 'Start a huddle',
      variant: st.call?.chat === chat.id ? 'toggled' : 'quiet',
      onPress: huddle,
    },
    {
      glyph: g.people,
      label: `${chat.members ?? 2} members`,
      onPress: act.tip ? () => act.tip(`${chat.members ?? 2} members`, g.people) : undefined,
    },
    { glyph: g.search, label: 'Search (Ctrl K)', onPress: act.switcher?.open },
  ];
  const quoted = st.replyTo && list.find((m) => m.id === st.replyTo);
  return (
    <div
      style={{
        height: '100%',
        display: 'flex',
        flexDirection: 'column',
        borderRadius: 22,
        background: 'var(--isla-sheet)',
      }}
    >
      <ChatHeader
        name={chat.name}
        detail={channel ? chat.topic : chat.presence === 'online' ? 'Active' : 'Away'}
        typing={typing ? `${typing.split(' ')[0]} is typing…` : null}
        face={!channel}
        glyph={chat.glyph}
        shape="square"
        actions={actions}
        height={56}
      />
      <div style={{ flex: 1, minHeight: 0 }}>
        {st.loading ? (
          <ThreadLoading flat />
        ) : list.length ? (
          <Thread
            list={list}
            flat
            {...slackFlat}
            typing={typing}
            echo={act.menu ? chat.echo : null}
            state={st}
            act={act}
            options={{ thread: true }}
            time={time}
          />
        ) : (
          <Beginning chat={chat} />
        )}
      </div>
      <Composer
        boxed
        voice={false}
        draft={st.draft}
        placeholder={`Message ${channel ? '#' : ''}${chat.name}`}
        quote={quoted ? { who: nameOf()(quoted.from), text: quoted.text } : null}
        editing={st.editing ? st.draft : null}
        onDraft={act.draft}
        onSend={act.send}
        onCancel={act.cancelReply}
        onAttach={act.tip ? () => act.tip('Attach opens the file picker', g.paperclip) : undefined}
      />
    </div>
  );
}

// The page in Slack's px. The thread sheet takes 400 + 8 from the right
// on 180 ms (slack-final: the sheet's curve), the channel giving way.
export function SlackPage({ history, time, state: st, act }) {
  const sheet = fixedTweenAt(
    changesOf(history, (s) => (s.thread ? 1 : 0)),
    time,
    180,
    ease.outCubic,
  );
  const left = P.rail + P.tabs;
  const mainX = left + P.list + P.gap;
  const mainW = P.w - mainX - 8 - sheet * (P.sheet + P.gap);
  const ws = st.workspace === 'norte' ? 'Studio Norte' : 'this workspace';
  return (
    <>
      <Region
        history={history}
        time={time}
        delay={80}
        x={0}
        y={0}
        width={P.rail}
        height={P.h}
        origin="left"
        label="Workspaces"
      >
        <WorkspaceRail history={history} time={time} state={st} act={act} />
      </Region>
      <Region
        history={history}
        time={time}
        delay={100}
        x={P.rail}
        y={0}
        width={P.w - P.rail}
        height={P.top}
        label="Search"
      >
        <TopBar act={act} workspace={ws} />
      </Region>
      <Region
        history={history}
        time={time}
        delay={110}
        x={P.rail}
        y={P.top}
        width={P.tabs}
        height={P.h - P.top}
        origin="left"
        label="Tabs"
      >
        <TabRail state={st} act={act} />
      </Region>
      <Region
        history={history}
        time={time}
        delay={120}
        x={left}
        y={P.top}
        width={P.list}
        height={P.h - P.top - 8}
        origin="left"
        label="Sidebar"
      >
        <Sidebar state={st} act={act} time={time} />
      </Region>
      <Region
        history={history}
        time={time}
        delay={170}
        x={mainX}
        y={P.top}
        width={mainW}
        height={P.h - P.top - 8}
        label="Channel"
      >
        {chatOf(st, st.chat) ? <Channel state={st} act={act} time={time} /> : null}
      </Region>
      {sheet > 0 ? (
        <div
          style={{
            position: 'absolute',
            top: P.top,
            right: 8,
            width: P.sheet,
            height: P.h - P.top - 8,
            opacity: sheet,
            transform: `translateX(${(1 - sheet) * 24}px)`,
          }}
        >
          <ThreadSheet history={history} state={st} act={act} time={time} />
        </div>
      ) : null}
      <Switcher history={history} time={time} state={st} act={act.switcher} width={P.w} height={P.h} />
    </>
  );
}
