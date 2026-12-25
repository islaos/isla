// Discord in the island: the server rail, the channel card, the channel on the sheet with round avatars, a BOT tag and the boxed composer, a voice channel's stage, and the member list that folds away.
import { EmptyState } from '../../kit/feedback/EmptyState.jsx';
import { Avatar } from '../../kit/identity/Avatar.jsx';
import { changesOf } from '../../pill/motion/deck.js';
import { ease, fixedTweenAt } from '../../pill/motion/tween.js';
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
import { discordFlat, discordMembers } from './discord-data.js';
import { ChannelCard, ServerRail } from './DiscordSide.jsx';
import { VoiceStage, voicePeople } from './DiscordVoice.jsx';

const P = panels.discord;

function Member({ m }) {
  const off = m.presence === 'offline';
  return (
    <li
      style={{
        display: 'flex',
        alignItems: 'center',
        gap: 10,
        height: 44,
        padding: '0 8px',
        borderRadius: 10,
        opacity: off ? 'var(--isla-offline)' : 1,
      }}
    >
      <Avatar name={m.name} size={32} presence={m.presence} ring="var(--isla-raised)" />
      <span style={{ flex: 1, minWidth: 0, display: 'grid' }}>
        <span style={{ display: 'flex', alignItems: 'center', gap: 6, minWidth: 0 }}>
          <span
            style={{
              fontSize: 14,
              fontWeight: 600,
              color: m.role ? 'var(--isla-accent)' : 'var(--isla-ink)',
              overflow: 'hidden',
              textOverflow: 'ellipsis',
              whiteSpace: 'nowrap',
            }}
          >
            {m.name}
          </span>
          {m.bot ? (
            <span
              style={{
                fontSize: 10.5,
                fontWeight: 700,
                color: 'var(--isla-accent)',
                background: 'var(--isla-accentTint)',
                borderRadius: 6,
                padding: '1px 5px',
              }}
            >
              BOT
            </span>
          ) : null}
        </span>
        {m.activity && !off ? (
          <span
            style={{
              fontSize: 12,
              color: 'var(--isla-inkDim)',
              overflow: 'hidden',
              textOverflow: 'ellipsis',
              whiteSpace: 'nowrap',
            }}
          >
            {m.activity}
          </span>
        ) : null}
      </span>
    </li>
  );
}

// The member list (Discord's 240, 220 here): online, then offline, each
// under a caps heading with its count.
function Members() {
  const online = discordMembers.filter((m) => m.presence !== 'offline');
  const offline = discordMembers.filter((m) => m.presence === 'offline');
  const head = {
    margin: '14px 8px 4px',
    fontSize: 11.5,
    fontWeight: 700,
    letterSpacing: 0.4,
    textTransform: 'uppercase',
    color: 'var(--isla-inkDim)',
  };
  return (
    <aside
      aria-label="Members"
      style={{
        height: '100%',
        overflowY: 'auto',
        borderRadius: 22,
        background: 'var(--isla-raised)',
        padding: '0 8px',
      }}
    >
      <h3 style={head}>Online, {online.length}</h3>
      <ul style={{ listStyle: 'none', margin: 0, padding: 0 }}>
        {online.map((m) => (
          <Member key={m.name} m={m} />
        ))}
      </ul>
      <h3 style={head}>Offline, {offline.length}</h3>
      <ul style={{ listStyle: 'none', margin: 0, padding: 0 }}>
        {offline.map((m) => (
          <Member key={m.name} m={m} />
        ))}
      </ul>
    </aside>
  );
}

function Body({ state: st, act, time, chat, typing }) {
  const list = messagesOf(st);
  if (st.loading) return <ThreadLoading flat />;
  if (chat.kind === 'voice') return <VoiceStage state={st} act={act} time={time} chat={chat} />;
  if (!list.length)
    return (
      <EmptyState
        glyph={g.pound}
        title={`Welcome to #${chat.name}`}
        body={`This is the start of #${chat.name}. ${chat.topic}.`}
      />
    );
  return (
    <Thread
      list={list}
      flat
      {...discordFlat}
      typing={typing}
      echo={act.menu ? chat.echo : null}
      state={st}
      act={act}
      options={{ thread: false }}
      time={time}
    />
  );
}

function Channel({ state: st, act, time }) {
  const chat = chatOf(st, st.chat);
  const voice = chat.kind === 'voice';
  const typing = st.typing?.chat === chat.id ? st.typing.who : null;
  const quoted = st.replyTo && messagesOf(st).find((m) => m.id === st.replyTo);
  const actions = [
    {
      glyph: g.pin,
      label: 'Pinned messages',
      onPress: act.tip ? () => act.tip('No pinned messages yet', g.pin) : undefined,
    },
    {
      glyph: g.people,
      label: st.members ? 'Hide the member list' : 'Show the member list',
      variant: st.members ? 'toggled' : 'quiet',
      onPress: act.patch ? () => act.patch((s) => ({ members: !s.members })) : undefined,
    },
    { glyph: g.search, label: 'Search (Ctrl K)', onPress: act.switcher?.open },
  ];
  const detail = voice ? `${voicePeople(st, chat).length} in voice` : chat.topic;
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
        detail={detail}
        typing={typing ? `${typing.split(' ')[0]} is typing…` : null}
        face={false}
        glyph={chat.glyph}
        actions={actions}
        height={52}
      />
      <div style={{ flex: 1, minHeight: 0 }}>
        <Body state={st} act={act} time={time} chat={chat} typing={typing} />
      </div>
      {voice ? null : (
        <Composer
          boxed
          voice={false}
          draft={st.draft}
          placeholder={`Message #${chat.name}`}
          quote={quoted ? { who: nameOf()(quoted.from), text: quoted.text } : null}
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

// The page in Discord's px. The member list slides out to the right on
// 200 ms out-cubic and the channel takes its width (proposed timing).
export function DiscordPage({ history, time, state: st, act }) {
  const m = fixedTweenAt(
    changesOf(history, (s) => (s.members ? 1 : 0)),
    time,
    200,
    ease.outCubic,
  );
  const mainX = P.rail + P.list + P.gap;
  const membersW = P.members + P.gap;
  const mainW = P.w - mainX - membersW * m;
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
        label="Servers"
      >
        <ServerRail history={history} time={time} state={st} act={act} />
      </Region>
      <Region
        history={history}
        time={time}
        delay={120}
        x={P.rail}
        y={0}
        width={P.list}
        height={P.h}
        origin="left"
        label="Channels"
      >
        <ChannelCard state={st} act={act} time={time} />
      </Region>
      <Region history={history} time={time} delay={170} x={mainX} y={0} width={mainW} height={P.h} label="Channel">
        {chatOf(st, st.chat) ? <Channel state={st} act={act} time={time} /> : null}
      </Region>
      {m > 0 ? (
        <Region
          history={history}
          time={time}
          delay={220}
          x={P.w - P.members + (1 - m) * 24}
          y={0}
          width={P.members}
          height={P.h}
          origin="right"
          label="Member list"
        >
          <div style={{ height: '100%', opacity: m }}>
            <Members />
          </div>
        </Region>
      ) : null}
      <Switcher history={history} time={time} state={st} act={act.switcher} width={P.w} height={P.h} />
    </>
  );
}
