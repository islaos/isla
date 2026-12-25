// WhatsApp in the island: the folding list card with search and chips, the conversation on the sheet, recents in the header while folded, the Ctrl+K switcher and the call card.
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { Note } from '../../kit/feedback/EmptyState.jsx';
import { Avatar } from '../../kit/identity/Avatar.jsx';
import { Badge } from '../../kit/identity/Badge.jsx';
import { changesOf } from '../../pill/motion/deck.js';
import { ease, fixedTweenAt } from '../../pill/motion/tween.js';
import { chatOf, messagesOf, unreadTotal, visibleChats } from '../parts/chat-model.js';
import { chatMotion, panels } from '../parts/chat-spec.js';
import { Region } from '../parts/frame/Panel.jsx';
import { chatGlyphs as g } from '../parts/glyphs.js';
import { ChatList, Chips, ListHead } from '../parts/list/ChatList.jsx';
import { EmptyPane, ListLoading, ThreadLoading } from '../parts/list/Placeholders.jsx';
import { Switcher } from '../parts/list/Switcher.jsx';
import { ChatHeader } from '../parts/thread/ChatHeader.jsx';
import { Composer } from '../parts/thread/Composer.jsx';
import { Thread } from '../parts/thread/Thread.jsx';
import { CallCard } from '../parts/frame/CallCard.jsx';
import { CallsList, StatusList, StatusViewer, TabBar } from './WhatsAppTabs.jsx';

const P = panels.whatsapp;
const groupTyping = (who, chat) => (chat.kind === 'group' ? `${who.split(' ')[0]} is typing…` : 'typing…');

const tabHead = { status: 'Status', calls: 'Calls' };

function Chats({ state: st, act }) {
  const chats = visibleChats(st);
  return (
    <>
      {st.loading ? (
        <ListLoading />
      ) : (
        <ChatList
          chats={chats}
          selected={st.chat}
          typing={st.typing}
          typingText={groupTyping}
          onOpen={act.openChat}
          onMenu={act.menu ? (e, id) => act.menu(e, 'chat', id) : undefined}
        />
      )}
      {!st.loading && !chats.length ? (
        <Note>
          {st.filter === 'unread' ? 'Nothing unread. You are all caught up.' : `No chat matches “${st.search}”.`}
        </Note>
      ) : null}
    </>
  );
}

// The list card: Chats, Status or Calls over the tab bar at its foot.
function ListCard({ state: st, act }) {
  const tab = st.tab ?? 'chats';
  const unread = st.chats.filter((c) => c.unread || c.marked).length;
  const chips = [
    { id: 'all', text: 'All' },
    { id: 'unread', text: 'Unread', count: unread },
    { id: 'groups', text: 'Groups' },
  ];
  const fresh = st.statuses?.filter((x) => !x.seen).length;
  const missed = st.calls?.filter((c) => c.dir === 'missed').length;
  const pick = act.patch ? (id) => act.patch({ tab: id, watching: null }) : undefined;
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
      {tab === 'chats' ? (
        <ListHead
          title="Chats"
          actions={[
            { glyph: g.plus, label: 'New chat', onPress: act.switcher?.open },
            { glyph: g.menu, label: 'Fold the list (Ctrl B)', onPress: act.fold },
          ]}
          search={st.search}
          onSearch={act.search ?? null}
        />
      ) : (
        <ListHead
          title={tabHead[tab]}
          actions={[
            {
              glyph: tab === 'calls' ? g.phone : g.camera,
              label: tab === 'calls' ? 'New call' : 'New status',
              onPress: act.switcher?.open,
            },
          ]}
        />
      )}
      {tab === 'chats' ? <Chips chips={chips} value={st.filter} onPick={act.filter} /> : null}
      <div style={{ flex: 1, minHeight: 0, overflowY: 'auto' }}>
        {tab === 'chats' ? (
          <Chats state={st} act={act} />
        ) : tab === 'status' ? (
          <StatusList state={st} act={act} />
        ) : (
          <CallsList state={st} act={act} />
        )}
      </div>
      {st.statuses ? (
        <TabBar value={tab} badges={{ chats: unread, status: fresh, calls: missed }} onPick={pick} />
      ) : null}
    </div>
  );
}

// recents.css: while folded, the chats with news as 32 px faces in a
// raised pill, each with its badge; a press opens it.
function Recents({ state: st, act }) {
  const recent = st.chats.filter((c) => c.id !== st.chat && !c.archived).slice(0, 5);
  return (
    <div
      role="list"
      aria-label="Recent chats"
      style={{ display: 'flex', gap: 6, padding: '4px 6px', borderRadius: 22, background: 'var(--isla-raised)' }}
    >
      {recent.map((c) => (
        <button
          key={c.id}
          role="listitem"
          type="button"
          aria-label={`${c.name}${c.unread ? `, ${c.unread} unread` : ''}`}
          onClick={act.openChat ? () => act.openChat(c.id) : undefined}
          style={{
            appearance: 'none',
            border: 0,
            padding: 0,
            background: 'transparent',
            position: 'relative',
            cursor: 'pointer',
            borderRadius: 16,
          }}
        >
          <Avatar name={c.name} size={32} ring="var(--isla-raised)" />
          {c.unread ? (
            <span style={{ position: 'absolute', top: -5, right: -7 }}>
              <Badge count={c.unread} size="sm" tone={c.muted ? 'neutral' : 'accent'} />
            </span>
          ) : null}
        </button>
      ))}
    </div>
  );
}

function Conversation({ history, time, state: st, act, folded }) {
  const chat = chatOf(st, st.chat);
  const list = messagesOf(st);
  const quoted = st.replyTo && list.find((m) => m.id === st.replyTo);
  const typing = st.typing?.chat === chat.id ? st.typing.who : null;
  const toggle = (
    <CircleButton
      glyph={g.menu}
      label={folded ? 'Show the list (Ctrl B)' : 'Fold the list (Ctrl B)'}
      size={36}
      variant={folded ? 'default' : 'quiet'}
      onPress={act.fold}
    />
  );
  const actions = [
    { glyph: g.video, label: 'Video call', onPress: act.call ? () => act.call('video') : undefined },
    { glyph: g.phone, label: 'Voice call', onPress: act.call ? () => act.call('voice') : undefined },
    { glyph: g.search, label: 'Search in chat (Ctrl K)', onPress: act.switcher?.open },
  ];
  return (
    <div style={{ height: '100%', display: 'flex', flexDirection: 'column' }}>
      <ChatHeader
        name={chat.name}
        detail={chat.members ?? (chat.presence === 'online' ? 'online' : 'last seen today at 11:02')}
        typing={typing ? groupTyping(typing, chat) : null}
        lead={toggle}
        actions={actions}
      >
        {folded ? <Recents state={st} act={act} /> : null}
      </ChatHeader>
      <div style={{ flex: 1, minHeight: 0 }}>
        {st.loading ? (
          <ThreadLoading />
        ) : (
          <Thread
            list={list}
            group={chat.kind === 'group'}
            typing={typing}
            echo={act.menu ? chat.echo : null}
            state={st}
            act={act}
            time={time}
          />
        )}
      </div>
      <Composer
        draft={st.draft}
        quote={
          quoted ? { who: quoted.from === 'me' ? 'yourself' : quoted.from, text: quoted.text ?? 'Attachment' } : null
        }
        editing={st.editing ? st.draft : null}
        onDraft={act.draft}
        onSend={act.send}
        onCancel={act.cancelReply}
        onAttach={act.tip ? () => act.tip('Attach opens the file picker', g.paperclip) : undefined}
      />
    </div>
  );
}

// The page in WhatsApp's own px. The fold slides the list card out on
// 240 ms (drawer.js / layout.css), the conversation taking its room.
export function WhatsAppPage({ history, time, state: st, act }) {
  const f = fixedTweenAt(
    changesOf(history, (s) => (s.folded ? 1 : 0)),
    time,
    chatMotion.foldMs,
    ease.outCubic,
  );
  const listW = P.list + P.gap;
  const x = listW * (1 - f);
  return (
    <>
      <Region
        history={history}
        time={time}
        delay={120}
        x={-listW * f}
        y={0}
        width={P.list}
        height={P.h}
        origin="left"
        label="Chat list"
      >
        <ListCard state={st} act={act} />
      </Region>
      <Region history={history} time={time} delay={170} x={x} y={0} width={P.w - x} height={P.h} label="Conversation">
        {st.tab === 'status' ? (
          st.watching ? (
            <StatusViewer state={st} time={time} act={act} />
          ) : (
            <EmptyPane
              glyph={g.recordCircle}
              title="Pick an update to watch"
              keys={[
                ['Esc', 'close an update'],
                ['Ctrl K', 'find a chat'],
              ]}
            />
          )
        ) : st.tab === 'calls' ? (
          <EmptyPane
            glyph={g.phone}
            title="Press a call to call back"
            keys={[
              ['Ctrl K', 'find someone'],
              ['Esc', 'end a call'],
            ]}
          />
        ) : st.chat && chatOf(st, st.chat) ? (
          <Conversation history={history} time={time} state={st} act={act} folded={f > 0.5} />
        ) : (
          <EmptyPane
            glyph={g.whatsapp}
            title={unreadTotal(st) ? `${unreadTotal(st)} unread messages` : 'No chat open'}
            keys={[
              ['Ctrl K', 'find a chat'],
              ['Ctrl B', 'fold the list'],
              ['Alt ←', 'last chat'],
            ]}
          />
        )}
      </Region>
      <Switcher history={history} time={time} state={st} act={act.switcher} width={P.w} height={P.h} />
      <CallCard history={history} time={time} state={st} act={act} width={P.w} height={P.h} />
    </>
  );
}
