// The call in progress, as the island's card: the title with the time in the call, who is in it (the speaker ringed), and the microphone, camera, screen share and a red Leave.
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { Avatar } from '../../kit/identity/Avatar.jsx';
import { Glyph } from '../../pill/content/bits.jsx';
import { people } from '../data/events.js';
import { Press } from '../parts/Press.jsx';

// c-call-open (the shell's call card): 420 wide, radius 34, pad 16; the
// controls 44 round. Proposed: Leave is a 44 high danger capsule with its
// word (the shell had a red circle that read as record), the speaker
// wears a 2 px success ring, and the elapsed time is tabular so it never
// jitters.
export const callSpec = { width: 420, pad: 16, head: 40, face: 36, control: 44, leave: 104, gap: 16 };

export const callHeight = () => callSpec.pad * 2 + callSpec.head + callSpec.face + callSpec.control + callSpec.gap * 2;

const elapsedText = (s) => `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, '0')}`;

function Faces({ guests, speaking }) {
  const shown = guests.slice(0, 6);
  return (
    <div
      role="list"
      aria-label="In the call"
      style={{ display: 'flex', alignItems: 'center', gap: 8, height: callSpec.face }}
    >
      {['mira', ...shown].map((g) => (
        <span
          role="listitem"
          key={g}
          aria-label={`${people[g].name}${g === speaking ? ', speaking' : ''}`}
          style={{
            borderRadius: '50%',
            boxShadow: g === speaking ? '0 0 0 2px var(--isla-sheet), 0 0 0 4px var(--isla-success)' : undefined,
          }}
        >
          <Avatar name={people[g].name} size={callSpec.face} />
        </span>
      ))}
      <span style={{ fontSize: 12, color: 'var(--isla-inkDim)', marginLeft: 4 }}>{shown.length + 1} in the call</span>
    </div>
  );
}

// `event`, `elapsed` seconds, `devices` ({mic, cam, share}), `speaking`
// (a guest id), `act` ({toggleMic, toggleCam, toggleShare, leave, expand}).
export function CallCard({ event: e, elapsed, devices = { mic: true, cam: false, share: false }, speaking, act = {} }) {
  const s = callSpec;
  return (
    <div
      role="group"
      aria-label={`In the call, ${e.title}`}
      style={{
        position: 'absolute',
        inset: 0,
        padding: s.pad,
        display: 'grid',
        gridTemplateRows: `${s.head}px ${s.face}px ${s.control}px`,
        gap: s.gap,
      }}
    >
      <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
        <span
          aria-hidden="true"
          style={{ width: 8, height: 8, borderRadius: 4, background: 'var(--isla-success)', flex: 'none' }}
        />
        <div style={{ flex: 1, minWidth: 0, display: 'grid' }}>
          <span
            style={{
              fontSize: 15,
              fontWeight: 700,
              whiteSpace: 'nowrap',
              overflow: 'hidden',
              textOverflow: 'ellipsis',
            }}
          >
            {e.title}
          </span>
          <span role="timer" style={{ fontSize: 12, color: 'var(--isla-inkDim)', fontVariantNumeric: 'tabular-nums' }}>
            In the call for {elapsedText(elapsed)}
          </span>
        </div>
        <CircleButton
          glyph={glyphs.openInNew}
          label="Open the call window"
          size={32}
          variant="quiet"
          onPress={act.expand}
        />
      </div>
      <Faces guests={e.guests ?? []} speaking={speaking} />
      <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
        <CircleButton
          glyph={devices.mic ? glyphs.microphone : glyphs.microphoneOff}
          label="Microphone"
          aria-pressed={devices.mic}
          size={s.control}
          variant={devices.mic ? 'default' : 'solid'}
          onPress={act.toggleMic}
        />
        <CircleButton
          glyph={glyphs.camera}
          label="Camera"
          aria-pressed={devices.cam}
          size={s.control}
          variant={devices.cam ? 'default' : 'dim'}
          onPress={act.toggleCam}
        />
        <CircleButton
          glyph={0xf1483}
          label="Share screen"
          aria-pressed={devices.share}
          size={s.control}
          variant={devices.share ? 'on' : 'default'}
          onPress={act.toggleShare}
        />
        <span style={{ flex: 1 }} />
        <Press
          kind="capsule"
          radius={s.control / 2}
          face="var(--isla-danger)"
          onPress={act.leave}
          style={{ width: s.leave, height: s.control }}
        >
          <span
            style={{
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
              gap: 8,
              height: s.control,
              color: 'var(--isla-inkOnDanger)',
              fontSize: 13,
              fontWeight: 700,
            }}
          >
            <Glyph code={0xf03f5} size={18} color="var(--isla-inkOnDanger)" />
            Leave
          </span>
        </Press>
      </div>
    </div>
  );
}
