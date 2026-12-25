// The meeting about to start, as the island's card: a pulsing call tile, the countdown in story time, who is coming, the link, the microphone and camera you join with, and Join, Snooze or Not going.
import { Button } from '../../kit/buttons/Button.jsx';
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { Avatar } from '../../kit/identity/Avatar.jsx';
import { Glyph } from '../../pill/content/bits.jsx';
import { guestAnswers } from '../app/detail/Guests.jsx';
import { people } from '../data/events.js';
import { rangeText } from '../data/time.js';
import { Pulse } from '../parts/Pulse.jsx';

// c-meet-presala (the shell's pre-call card): 420 wide, radius 34, pad
// 16; the call tile 46 radius 14 on successTint; faces 28 (overlapping
// by 8 there); the link 40 radius 16 on fill; buttons md 36. Proposed:
// faces 4 apart so every initial reads, the
// countdown ticks by the second, the devices are set before joining (the
// shell joined with both on), and Snooze is one minute, not five.
export const waitingSpec = {
  width: 420,
  pad: 16,
  tile: 46,
  tileRadius: 14,
  face: 28,
  faceGap: 4,
  link: 40,
  linkRadius: 16,
  gap: 14,
  rows: [46, 28, 40, 36, 36],
};

export const waitingHeight = () =>
  waitingSpec.pad * 2 + waitingSpec.rows.reduce((a, b) => a + b, 0) + waitingSpec.gap * (waitingSpec.rows.length - 1);

const clockText = (s) => `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, '0')}`;

function Head({ event: e, left, time }) {
  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: 12, height: waitingSpec.tile }}>
      <Pulse time={time} size={waitingSpec.tile} radius={waitingSpec.tileRadius}>
        <span
          style={{
            display: 'grid',
            placeItems: 'center',
            width: waitingSpec.tile,
            height: waitingSpec.tile,
            borderRadius: waitingSpec.tileRadius,
            background: 'var(--isla-successTint)',
          }}
        >
          <Glyph code={glyphs.video} size={22} color="var(--isla-success)" />
        </span>
      </Pulse>
      <div style={{ flex: 1, minWidth: 0, display: 'grid', gap: 2 }}>
        <span
          style={{ fontSize: 15, fontWeight: 700, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}
        >
          {e.title}
        </span>
        <span style={{ fontSize: 13, color: 'var(--isla-inkDim)', fontVariantNumeric: 'tabular-nums' }}>
          {left > 0 ? (
            <>
              Starts in <b style={{ color: 'var(--isla-success)' }}>{clockText(left)}</b>
            </>
          ) : (
            <b style={{ color: 'var(--isla-success)' }}>Starting now</b>
          )}
          , {rangeText(e)}
        </span>
      </div>
    </div>
  );
}

function Faces({ guests }) {
  const a = guestAnswers(guests);
  const count = (v) => a.filter((g) => g.answer === v).length;
  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: 10, height: waitingSpec.face }}>
      <span style={{ display: 'flex' }}>
        {guests.map((g, i) => (
          <Avatar
            key={g}
            name={people[g].name}
            size={waitingSpec.face}
            ring="var(--isla-sheet)"
            style={{ marginLeft: i ? waitingSpec.faceGap : 0 }}
          />
        ))}
      </span>
      <span style={{ fontSize: 12, color: 'var(--isla-inkDim)' }}>
        {count('yes')} going, {count('maybe')} maybe, {count('waiting')} not answered
      </span>
    </div>
  );
}

// `event`, `seconds` left (from the story's now), `time`, `devices`
// ({mic, cam}), `act` ({join, snooze, decline, copy, toggleMic, toggleCam}).
export function WaitingCard({ event: e, seconds, time, devices = { mic: true, cam: false }, act = {} }) {
  const s = waitingSpec;
  return (
    <div
      role="group"
      aria-label={`${e.title}, about to start`}
      style={{
        position: 'absolute',
        inset: 0,
        padding: s.pad,
        display: 'grid',
        gridTemplateRows: s.rows.map((r) => `${r}px`).join(' '),
        gap: s.gap,
      }}
    >
      <Head event={e} left={seconds} time={time} />
      <Faces guests={e.guests ?? []} />
      <div
        style={{
          display: 'flex',
          alignItems: 'center',
          gap: 10,
          padding: '0 4px 0 14px',
          borderRadius: s.linkRadius,
          background: 'var(--isla-fill)',
          fontSize: 13,
        }}
      >
        <Glyph code={glyphs.link} size={16} color="var(--isla-inkDim)" />
        <span style={{ flex: 1, fontFamily: 'inherit', color: 'var(--isla-inkDim)' }}>{e.meet}</span>
        <CircleButton glyph={glyphs.copy} label="Copy the call link" size={32} variant="quiet" onPress={act.copy} />
      </div>
      <div style={{ display: 'flex', alignItems: 'center', gap: 8, fontSize: 13, color: 'var(--isla-inkDim)' }}>
        <span style={{ flex: 1 }}>Join with</span>
        <CircleButton
          glyph={devices.mic ? glyphs.microphone : glyphs.microphoneOff}
          label={devices.mic ? 'Microphone on' : 'Microphone off'}
          size={36}
          variant={devices.mic ? 'default' : 'dim'}
          aria-pressed={devices.mic}
          onPress={act.toggleMic}
        />
        <CircleButton
          glyph={glyphs.camera}
          label={devices.cam ? 'Camera on' : 'Camera off'}
          size={36}
          variant={devices.cam ? 'default' : 'dim'}
          aria-pressed={devices.cam}
          onPress={act.toggleCam}
        />
      </div>
      <div style={{ display: 'flex', gap: 8 }}>
        <Button variant="primary" glyph={glyphs.video} onPress={act.join} style={{ flex: 1 }}>
          Join
        </Button>
        <Button onPress={act.snooze}>Snooze 1 min</Button>
        <Button variant="quiet" onPress={act.decline}>
          Not going
        </Button>
      </div>
    </div>
  );
}
