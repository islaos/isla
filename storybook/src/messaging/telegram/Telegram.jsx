// Telegram in the island: the list card with search and folder tabs that count their news, pinned chats on top, the conversation with bubbles and ticks, a channel's mute bar, Saved Messages, the switcher and the call card.
import { EmptyState, Note } from '../../kit/feedback/EmptyState.jsx';
import { bare } from '../../kit/core/Layers.jsx';
import { chatOf, messagesOf, muteChat, unreadTotal, visibleChats } from '../parts/chat-model.js';
import { panels } from '../parts/chat-spec.js';
import { CallCard } from '../parts/frame/CallCard.jsx';
import { Region } from '../parts/frame/Panel.jsx';
import { chatGlyphs as g } from '../parts/glyphs.js';
import { ChatList, Chips, ListHead } from '../parts/list/ChatList.jsx';
import { EmptyPane, ListLoading, ThreadLoading } from '../parts/list/Placeholders.jsx';
import { Switcher } from '../parts/list/Switcher.jsx';
import { ChatHeader } from '../parts/thread/ChatHeader.jsx';
import { Composer } from '../parts/thread/Composer.jsx';
import { Thread } from '../parts/thread/Thread.jsx';
import { inFolder, tgFolders } from './telegram-data.js';

const P = panels.telegram;
const typingOf = (who, chat) => (chat.kind === 'group' ? `${who.split(' ')[0]} is typing…` : 'typing…');

function ListCard({ state: st, act }) {
  const chats = visibleChats({ ...st, filter: 'all' }).filter(inFolder(st.filter));
  const chips = tgFolders.map((f) => ({
    ...f,
    count:
      f.id === 'all'
        ? undefined
        : st.chats.filter((c) => !c.muted && (c.unread || c.marked) && inFolder(f.id)(c)).length || undefined,
  }));
  const none =
    st.filter === 'unread'
      ? 'Nothing unread. You are all caught up.'
      : st.search
        ? `No chat matches “${st.search}”.`
        : 'No chats in this folder yet.';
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
      <ListHead
        title="Chats"
        actions={[{ glyph: g.pencil, label: 'New message', onPress: act.switcher?.open }]}
        search={st.search}
        onSearch={act.search ?? null}
        placeholder="Search"
      />
      <Chips chips={chips} value={st.filter} onPick={act.filter} label="Folders" />
      <div style={{ flex: 1, minHeight: 0, overflowY: 'auto' }}>
        {st.loading ? (
          <ListLoading />
        ) : (
          <ChatList
            chats={chats}
            selected={st.chat}
            typing={st.typing}
            typingText={(who) => `${who.split(' ')[0]} is typing…`}
            onOpen={act.openChat}
            onMenu={act.menu ? (e, id) => act.menu(e, 'chat', id) : undefined}
          />
        )}
        {!st.loading && !chats.length ? <Note>{none}</Note> : null}
      </div>
    </div>
  );
}

// A channel's foot for a subscriber: one wide button that mutes or
// unmutes, where the composer would be (Telegram's own channel bar).
function ChannelBar({ chat, act }) {
  const flip = act.patch ? () => act.patch((s, at) => muteChat(s, chat.id, at)) : undefined;
  return (
    <div style={{ padding: '8px 14px 12px' }}>
      <button
        type="button"
        onClick={flip}
        style={{
          ...bare,
          width: '100%',
          height: 44,
          borderRadius: 22,
          background: 'var(--isla-fill)',
          color: 'var(--isla-accent)',
          fontSize: 14,
          fontWeight: 700,
          cursor: flip ? 'pointer' : 'default',
        }}
      >
        {chat.muted ? 'Unmute' : 'Mute'}
      </button>
    </div>
  );
}

function detailOf(chat) {
  if (chat.id === 'saved') return 'Notes and forwards, only you see them';
  if (chat.members) return chat.members;
  return chat.presence === 'online' ? 'online' : 'last seen recently';
}

function Body({ state: st, act, time, chat, typing }) {
  const list = messagesOf(st);
  if (st.loading) return <ThreadLoading />;
  if (!list.length && chat.id === 'saved')
    return (
      <EmptyState
        glyph={g.bookmark}
        title="Your cloud space"
        body="Forward messages here to keep them, or jot down notes. They sync to every device."
      />
    );
  return (
    <Thread
      list={list}
      group={chat.kind === 'group'}
      typing={typing}
      echo={act.menu ? chat.echo : null}
      state={st}
      act={act}
      time={time}
    />
  );
}

function Conversation({ state: st, act, time }) {
  const chat = chatOf(st, st.chat);
  const quoted = st.replyTo && messagesOf(st).find((m) => m.id === st.replyTo);
  const typing = st.typing?.chat === chat.id ? st.typing.who : null;
  const actions = [
    { glyph: g.search, label: 'Search in chat (Ctrl F)', onPress: act.switcher?.open },
    ...(chat.kind === 'dm' && chat.id !== 'saved'
      ? [{ glyph: g.phone, label: 'Call', onPress: act.call ? () => act.call('voice') : undefined }]
      : []),
    {
      glyph: g.dotsVertical,
      label: 'More',
      onPress: act.tip ? () => act.tip('Chat info, mute, clear history', g.dotsVertical) : undefined,
    },
  ];
  return (
    <div style={{ height: '100%', display: 'flex', flexDirection: 'column' }}>
      <ChatHeader
        name={chat.name}
        detail={detailOf(chat)}
        typing={typing ? typingOf(typing, chat) : null}
        glyph={chat.glyph}
        actions={actions}
      />
      <div style={{ flex: 1, minHeight: 0 }}>
        <Body state={st} act={act} time={time} chat={chat} typing={typing} />
      </div>
      {chat.kind === 'channel' ? (
        <ChannelBar chat={chat} act={act} />
      ) : (
        <Composer
          draft={st.draft}
          placeholder="Write a message…"
          quote={
            quoted ? { who: quoted.from === 'me' ? 'yourself' : quoted.from, text: quoted.text ?? 'Attachment' } : null
          }
          editing={st.editing ? st.draft : null}
          onDraft={act.draft}
          onSend={act.send}
          onCancel={act.cancelReply}
          onAttach={act.tip ? () => act.tip('Attach opens the file picker', g.paperclip) : undefined}
        />
      )}
    </div>
  );
}

// The page in Telegram Desktop's px: the 300 list card, then the chat.
export function TelegramPage({ history, time, state: st, act }) {
  const x = P.list + P.gap;
  const open = st.chat && chatOf(st, st.chat);
  return (
    <>
      <Region
        history={history}
        time={time}
        delay={120}
        x={0}
        y={0}
        width={P.list}
        height={P.h}
        origin="left"
        label="Chat list"
      >
        <ListCard state={st} act={act} />
      </Region>
      <Region history={history} time={time} delay={170} x={x} y={0} width={P.w - x} height={P.h} label="Conversation">
        {open ? (
          <Conversation state={st} act={act} time={time} />
        ) : (
          <EmptyPane
            glyph={g.telegram}
            title={unreadTotal(st) ? `${unreadTotal(st)} unread messages` : 'Select a chat to start messaging'}
            keys={[
              ['Ctrl K', 'find a chat'],
              ['Esc', 'close the chat'],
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
