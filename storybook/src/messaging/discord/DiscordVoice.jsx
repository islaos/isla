// Discord's voice in the island: who talks (a green ring from story time), the people under a voice channel, the Voice Connected panel and the stage with a tile per person and the call controls.
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { Avatar } from '../../kit/identity/Avatar.jsx';
import { Glyph } from '../../pill/content/bits.jsx';
import { chatOf } from '../parts/chat-model.js';
import { chatGlyphs as g } from '../parts/glyphs.js';
import { me } from '../parts/people.js';

// A voice tile: radius 16 on `raised`, a 72 face, the speaking ring 3 px
// in `success` (Discord's green ring, proposed widths).
export const voiceSpec = { tile: 16, face: 72, ring: 3, small: 24, row: 28 };

const seed = (name) => [...name].reduce((n, c) => n + c.charCodeAt(0), 0);

const level = (name, t) => {
  const k = seed(name);
  return Math.sin(t * (1.3 + (k % 5) * 0.21) + k);
};

// Who is talking at story time `t`: each voice on its own slow wave, the
// loudest in `room` always talks and anyone else on a high crest joins,
// so the rings come and go the same way on every render. Muted is silent.
export function speaking(name, t, muted = false, room = [name]) {
  if (muted) return false;
  const mine = level(name, t);
  return mine > 0.7 || room.every((other) => level(other, t) <= mine);
}

// Who sits in voice channel `chat`: its people, and me while connected.
export function voicePeople(st, chat) {
  const here = st.call?.kind === 'voice' && st.call.chat === chat.id;
  return here ? [...chat.members, me] : chat.members;
}

const ringOf = (on, width = 2) => ({
  display: 'inline-flex',
  borderRadius: '50%',
  boxShadow: on ? `0 0 0 ${width}px var(--isla-success)` : 'none',
  transition: 'box-shadow 90ms',
});

// The people under a voice channel in the sidebar: a 24 face each with
// the ring while they talk, my row dim and crossed while muted.
export function VoiceUsers({ state: st, chat, time }) {
  const who = voicePeople(st, chat);
  if (!who.length) return null;
  return (
    <ul
      aria-label={`In ${chat.name}`}
      style={{ listStyle: 'none', margin: 0, padding: '2px 0 4px 30px', display: 'grid', gap: 2 }}
    >
      {who.map((name) => {
        const mine = name === me;
        const muted = mine && !st.mic;
        const on = speaking(name, time, muted, who);
        return (
          <li key={name} style={{ display: 'flex', alignItems: 'center', gap: 8, height: voiceSpec.row, minWidth: 0 }}>
            <span style={ringOf(on)}>
              <Avatar name={name} size={voiceSpec.small} ring="var(--isla-raised)" />
            </span>
            <span
              style={{
                flex: 1,
                minWidth: 0,
                fontSize: 13,
                color: on ? 'var(--isla-ink)' : 'var(--isla-inkDim)',
                fontWeight: on ? 600 : 500,
                overflow: 'hidden',
                textOverflow: 'ellipsis',
                whiteSpace: 'nowrap',
              }}
            >
              {name}
            </span>
            {muted ? (
              <Glyph code={g.microphoneOff} size={14} color="var(--isla-danger)" style={{ marginRight: 8 }} />
            ) : null}
          </li>
        );
      })}
    </ul>
  );
}

const clockOf = (s) => `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, '0')}`;

// The Voice Connected strip over the user panel: the room, the server,
// the time in it, screen share and disconnect.
export function VoicePanel({ state: st, act, time, server }) {
  const room = chatOf(st, st.call.chat);
  const leave = act.patch ? () => act.patch({ call: null }) : undefined;
  return (
    <div
      role="region"
      aria-label="Voice connection"
      style={{
        margin: '0 8px 6px',
        padding: '8px 8px 8px 12px',
        borderRadius: 16,
        background: 'var(--isla-successTint)',
        display: 'flex',
        alignItems: 'center',
        gap: 8,
      }}
    >
      <span style={{ flex: 1, minWidth: 0, display: 'grid' }}>
        <span
          style={{
            display: 'flex',
            alignItems: 'center',
            gap: 6,
            fontSize: 13,
            fontWeight: 700,
            color: 'var(--isla-success)',
            whiteSpace: 'nowrap',
          }}
        >
          <Glyph code={g.phoneInTalk} size={16} color="var(--isla-success)" />
          Voice Connected
        </span>
        <span
          style={{
            fontSize: 12,
            color: 'var(--isla-inkDim)',
            overflow: 'hidden',
            textOverflow: 'ellipsis',
            whiteSpace: 'nowrap',
            fontVariantNumeric: 'tabular-nums',
          }}
        >
          {room?.name} / {server} · {clockOf(Math.max(0, time - st.call.at))}
        </span>
      </span>
      <CircleButton
        glyph={g.screenShare}
        label="Share your screen"
        size={30}
        variant="quiet"
        onPress={act.tip ? () => act.tip('Screen share picks a window', g.screenShare) : undefined}
      />
      <CircleButton
        glyph={g.phoneHangup}
        label="Disconnect"
        size={30}
        variant="on"
        style={{ background: 'var(--isla-danger)' }}
        onPress={leave}
      />
    </div>
  );
}

function Tile({ name, on, muted }) {
  return (
    <div
      role="listitem"
      aria-label={`${name}${on ? ', speaking' : ''}${muted ? ', muted' : ''}`}
      style={{
        position: 'relative',
        borderRadius: voiceSpec.tile,
        background: 'var(--isla-raised)',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        minHeight: 0,
        boxShadow: on ? `inset 0 0 0 ${voiceSpec.ring}px var(--isla-success)` : 'none',
        transition: 'box-shadow 90ms',
      }}
    >
      <Avatar name={name} size={voiceSpec.face} ring="var(--isla-raised)" />
      <span
        style={{
          position: 'absolute',
          left: 10,
          bottom: 10,
          display: 'flex',
          alignItems: 'center',
          gap: 6,
          maxWidth: 'calc(100% - 20px)',
          padding: '3px 10px',
          borderRadius: 10,
          background: 'var(--isla-overlay)',
          fontSize: 12.5,
          fontWeight: 600,
          color: 'var(--isla-ink)',
        }}
      >
        {muted ? <Glyph code={g.microphoneOff} size={14} color="var(--isla-danger)" /> : null}
        <span style={{ overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>{name}</span>
      </span>
    </div>
  );
}

// The voice channel on the sheet: a tile per person, then the controls;
// before joining, the people inside and a Join button.
export function VoiceStage({ state: st, act, time, chat }) {
  const here = st.call?.chat === chat.id;
  const who = voicePeople(st, chat);
  const join = act.patch ? () => act.patch((s, at) => ({ call: { chat: chat.id, kind: 'voice', at } })) : undefined;
  const flip = (key) => (act.patch ? () => act.patch((s) => ({ [key]: !s[key] })) : undefined);
  const cols = who.length > 4 ? 3 : 2;
  return (
    <div style={{ height: '100%', display: 'flex', flexDirection: 'column', gap: 12, padding: '0 16px 16px' }}>
      <div
        role="list"
        aria-label={`In ${chat.name}`}
        style={{
          flex: 1,
          minHeight: 0,
          display: 'grid',
          gap: 10,
          gridTemplateColumns: `repeat(${cols}, minmax(0, 1fr))`,
          gridAutoRows: 'minmax(0, 1fr)',
        }}
      >
        {who.map((name) => {
          const muted = name === me && !st.mic;
          return <Tile key={name} name={name} muted={muted} on={here && speaking(name, time, muted, who)} />;
        })}
        {who.length ? null : (
          <p
            style={{
              gridColumn: '1 / -1',
              alignSelf: 'center',
              justifySelf: 'center',
              margin: 0,
              fontSize: 14,
              color: 'var(--isla-inkDim)',
            }}
          >
            Nobody is here yet. Join and others see you in the sidebar.
          </p>
        )}
      </div>
      <div style={{ display: 'flex', justifyContent: 'center', gap: 10 }}>
        {here ? (
          <>
            <CircleButton
              glyph={st.mic ? g.microphone : g.microphoneOff}
              label={st.mic ? 'Mute' : 'Unmute'}
              size={44}
              variant={st.mic ? 'default' : 'solid'}
              onPress={flip('mic')}
            />
            <CircleButton
              glyph={g.video}
              label="Turn on camera"
              size={44}
              onPress={act.tip ? () => act.tip('The camera asks first', g.video) : undefined}
            />
            <CircleButton
              glyph={g.screenShare}
              label="Share your screen"
              size={44}
              onPress={act.tip ? () => act.tip('Screen share picks a window', g.screenShare) : undefined}
            />
            <CircleButton
              glyph={g.phoneHangup}
              label="Disconnect"
              size={44}
              variant="on"
              style={{ background: 'var(--isla-danger)' }}
              onPress={act.patch ? () => act.patch({ call: null }) : undefined}
            />
          </>
        ) : (
          <button
            type="button"
            onClick={join}
            style={{
              appearance: 'none',
              border: 0,
              font: 'inherit',
              height: 40,
              padding: '0 22px',
              borderRadius: 20,
              background: 'var(--isla-success)',
              color: 'var(--isla-inkOnAccent)',
              fontSize: 14,
              fontWeight: 700,
              cursor: join ? 'pointer' : 'default',
            }}
          >
            Join voice
          </button>
        )}
      </div>
    </div>
  );
}
