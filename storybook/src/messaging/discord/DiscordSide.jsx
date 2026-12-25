// Discord's left side in the island: the server rail with its pill, and the channel card with the server header, folding categories, people in voice, the Voice Connected strip and my user panel.
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { bare } from '../../kit/core/Layers.jsx';
import { RowPlaceholder } from '../../kit/feedback/Spinner.jsx';
import { Avatar } from '../../kit/identity/Avatar.jsx';
import { Glyph } from '../../pill/content/bits.jsx';
import { openChat } from '../parts/chat-model.js';
import { Rail } from '../parts/frame/Rail.jsx';
import { chatGlyphs as g } from '../parts/glyphs.js';
import { NavList } from '../parts/list/NavRow.jsx';
import { me } from '../parts/people.js';
import { discordSections, discordServers } from './discord-data.js';
import { VoicePanel, VoiceUsers } from './DiscordVoice.jsx';

export const serverName = (id) => discordServers.find((s) => s.id === id)?.name ?? 'Server';

export function ServerRail({ history, time, state, act }) {
  const add = (
    <CircleButton
      glyph={g.plus}
      label="Add a server"
      size={48}
      variant="quiet"
      onPress={act.tip ? () => act.tip('Create or join a server', g.plus) : undefined}
    />
  );
  const pick = act.patch ? (id) => act.patch({ server: id }) : undefined;
  return (
    <Rail
      items={discordServers}
      pick={(s) => s.server}
      history={history}
      time={time}
      state={state}
      label="Servers"
      onPick={pick}
      footer={<div style={{ paddingBottom: 12 }}>{add}</div>}
    />
  );
}

// My panel at the foot (Discord's 52 px user area): face, name, status,
// then mute, deafen and settings; deafen mutes too, as Discord does.
function UserPanel({ state: st, act }) {
  const flip = (patch) => (act.patch ? () => act.patch(patch) : undefined);
  const deaf = st.deaf;
  return (
    <div
      style={{
        display: 'flex',
        alignItems: 'center',
        gap: 6,
        height: 52,
        padding: '0 6px 0 10px',
        background: 'var(--isla-fill)',
      }}
    >
      <Avatar name={me} size={32} presence="online" ring="var(--isla-raised)" />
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
          {me}
        </span>
        <span style={{ fontSize: 11.5, color: 'var(--isla-inkDim)' }}>Online</span>
      </span>
      <CircleButton
        glyph={st.mic && !deaf ? g.microphone : g.microphoneOff}
        label={st.mic ? 'Mute' : 'Unmute'}
        size={30}
        variant={st.mic && !deaf ? 'quiet' : 'solid'}
        onPress={flip({ mic: !st.mic, deaf: false })}
      />
      <CircleButton
        glyph={deaf ? g.headphonesOff : g.headphones}
        label={deaf ? 'Undeafen' : 'Deafen'}
        size={30}
        variant={deaf ? 'solid' : 'quiet'}
        onPress={flip({ deaf: !deaf, mic: deaf })}
      />
      <CircleButton
        glyph={g.settings}
        label="User settings"
        size={30}
        variant="quiet"
        onPress={act.tip ? () => act.tip('Settings open in a sheet', g.settings) : undefined}
      />
    </div>
  );
}

function Loading() {
  return (
    <div role="status" aria-label="Loading channels" style={{ display: 'grid', gap: 4, padding: '12px 10px' }}>
      {[0, 1, 2, 3, 4, 5, 6, 7].map((i) => (
        <RowPlaceholder key={i} lead={20} lines={[0.35 + ((i * 3) % 5) / 10]} height={32} />
      ))}
    </div>
  );
}

// A voice row joins on press; a text row opens the channel.
function openOf(st, act) {
  if (!act.openChat) return undefined;
  return (id) => {
    const chat = st.chats.find((c) => c.id === id);
    if (chat?.kind !== 'voice' || st.call?.chat === id) return act.openChat(id);
    act.patch((s, at) => ({ ...openChat(s, id), call: { chat: id, kind: 'voice', at } }));
  };
}

export function ChannelCard({ state: st, act, time }) {
  const groups = discordSections.map((s) => ({ ...s, rows: st.chats.filter((c) => c.section === s.id) }));
  const fold = act.patch ? (id) => act.patch({ navFolded: { ...st.navFolded, [id]: !st.navFolded[id] } }) : undefined;
  const extra = (row) => (row.kind === 'voice' ? <VoiceUsers state={st} chat={row} time={time} /> : null);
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
      <button
        type="button"
        onClick={act.tip ? () => act.tip('Server menu: invite, settings, notifications', g.chevronDown) : undefined}
        style={{
          ...bare,
          display: 'flex',
          alignItems: 'center',
          gap: 6,
          height: 52,
          padding: '0 14px 0 16px',
          boxShadow: 'inset 0 -1px 0 var(--isla-line)',
          cursor: 'pointer',
        }}
      >
        <span
          style={{
            flex: 1,
            minWidth: 0,
            textAlign: 'left',
            fontSize: 16,
            fontWeight: 700,
            color: 'var(--isla-ink)',
            overflow: 'hidden',
            textOverflow: 'ellipsis',
            whiteSpace: 'nowrap',
          }}
        >
          {serverName(st.server)}
        </span>
        <Glyph code={g.chevronDown} size={18} color="var(--isla-inkDim)" />
      </button>
      <div style={{ flex: 1, minHeight: 0, overflowY: 'auto', paddingTop: 2 }}>
        {st.loading ? (
          <Loading />
        ) : (
          <NavList
            label="Channels"
            caps
            groups={groups}
            folded={st.navFolded}
            selected={st.chat}
            onOpen={openOf(st, act)}
            onFold={fold}
            extra={extra}
            onMenu={act.menu ? (e, id) => act.menu(e, 'chat', id) : undefined}
          />
        )}
      </div>
      {st.call?.kind === 'voice' ? (
        <VoicePanel state={st} act={act} time={time} server={serverName(st.server)} />
      ) : null}
      <UserPanel state={st} act={act} />
    </div>
  );
}
