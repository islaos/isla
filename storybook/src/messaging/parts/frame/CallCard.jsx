// A call inside the panel (proposed: WhatsApp Web's own call opens a 420x640 AppPopup window): the face with a ring that breathes while it rings, the timer once answered, and mute, camera and hang up.
import { CircleButton } from '../../../kit/buttons/CircleButton.jsx';
import { prefersReducedMotion } from '../../../kit/core/use-track.js';
import { Avatar } from '../../../kit/identity/Avatar.jsx';
import { changesOf } from '../../../pill/motion/deck.js';
import { revealAt, revealStyle } from '../../../pill/motion/tween.js';
import { chatOf } from '../chat-model.js';
import { chatGlyphs as g } from '../glyphs.js';

// 340 wide on `overlay`, radius 26, a 96 face; it rings 3 s, then counts.
export const callSpec = { width: 340, radius: 26, face: 96, ringFor: 3, button: 52 };

const clockOf = (s) => `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, '0')}`;

function Ring({ time, at }) {
  const ringing = time - at < callSpec.ringFor;
  if (!ringing || prefersReducedMotion()) return null;
  const k = ((time - at) % 1.2) / 1.2;
  return (
    <span
      aria-hidden="true"
      style={{
        position: 'absolute',
        inset: -6,
        borderRadius: '50%',
        border: '2px solid var(--isla-accent)',
        opacity: 1 - k,
        transform: `scale(${1 + k * 0.22})`,
      }}
    />
  );
}

// `state.call` {chat, kind 'voice' | 'video', at, muted, camera}; `act.patch`
// flips mute and camera, hang up clears it. `width`, `height` the page.
export function CallCard({ history, time, state: st, act = {}, width, height }) {
  const p = revealAt(
    changesOf(history, (s) => Boolean(s.call)),
    time,
    { inDuration: 220, outDuration: 140 },
  );
  const call = st.call;
  if (!call || p <= 0) return null;
  const chat = chatOf(st, call.chat) ?? { name: call.chat };
  const ringing = time - call.at < callSpec.ringFor;
  const status = ringing ? 'Ringing…' : clockOf(time - call.at - callSpec.ringFor);
  const flip = (key) => (act.patch ? () => act.patch({ call: { ...call, [key]: !call[key] } }) : undefined);
  const look = revealStyle(p, prefersReducedMotion() ? 1 : 0.94, 10);
  return (
    <div style={{ position: 'absolute', inset: 0, zIndex: 4 }}>
      <div
        aria-hidden="true"
        style={{ position: 'absolute', inset: 0, borderRadius: 28, background: 'var(--isla-scrim)', opacity: p }}
      />
      <div
        role="dialog"
        aria-label={`${call.kind === 'video' ? 'Video' : 'Voice'} call with ${chat.name}`}
        style={{
          position: 'absolute',
          left: (width - callSpec.width) / 2,
          top: Math.max(24, height / 2 - 200),
          width: callSpec.width,
          padding: '36px 24px 24px',
          display: 'grid',
          justifyItems: 'center',
          gap: 6,
          borderRadius: callSpec.radius,
          background: 'var(--isla-overlay)',
          boxShadow: '0 18px 48px var(--isla-shadow)',
          ...look,
        }}
      >
        <div style={{ position: 'relative', marginBottom: 12 }}>
          <Ring time={time} at={call.at} />
          <Avatar name={chat.name} size={callSpec.face} ring="var(--isla-overlay)" />
        </div>
        <div style={{ fontSize: 19, fontWeight: 700, color: 'var(--isla-ink)' }}>{chat.name}</div>
        <div
          aria-live="polite"
          style={{
            fontSize: 13,
            color: ringing ? 'var(--isla-inkDim)' : 'var(--isla-success)',
            fontVariantNumeric: 'tabular-nums',
            fontWeight: 600,
          }}
        >
          {call.kind === 'video' ? 'Video call' : 'Voice call'} · {status}
        </div>
        <div style={{ display: 'flex', gap: 14, marginTop: 22 }}>
          <CircleButton
            glyph={call.muted ? g.microphoneOff : g.microphone}
            label={call.muted ? 'Unmute' : 'Mute'}
            size={callSpec.button}
            variant={call.muted ? 'solid' : 'default'}
            onPress={flip('muted')}
          />
          <CircleButton
            glyph={call.camera ? g.video : g.videoOff}
            label={call.camera ? 'Turn camera off' : 'Turn camera on'}
            size={callSpec.button}
            variant={call.camera ? 'solid' : 'default'}
            onPress={flip('camera')}
          />
          <CircleButton
            glyph={g.phoneHangup}
            label="Hang up"
            size={callSpec.button}
            variant="on"
            onPress={act.patch ? () => act.patch({ call: null }) : undefined}
            style={{ background: 'var(--isla-danger)' }}
          />
        </div>
      </div>
    </div>
  );
}
