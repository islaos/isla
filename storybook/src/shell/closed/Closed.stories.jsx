// Shell/Closed stories: the island at rest with its workspace number or strip, music, status glyphs and in-use dots, a scripted tour and a live one.
import { useHistory } from '../../clock/history.js';
import { Hint } from '../../kit/core/Specimen.jsx';
import { now, workspaces } from '../data/fixtures.js';
import { ClosedIsland } from './ClosedIsland.jsx';

const base = {
  form: 'minimal',
  workspaces,
  active: 2,
  media: false,
  inUse: [],
  micMuted: false,
  awake: false,
  dnd: false,
  game: false,
};

const states = {
  minimal: base,
  workspaces: { ...base, form: 'full' },
  media: { ...base, media: true },
  inUse: { ...base, media: true, inUse: ['mic', 'camera'] },
  micMuted: { ...base, inUse: ['camera'], micMuted: true },
  status: { ...base, awake: true, dnd: true },
  busy: { ...base, form: 'full', media: true, inUse: ['recording', 'mic', 'screen'], micMuted: true, dnd: true },
};

function Frame({ children, caption }) {
  return (
    <div style={{ display: 'grid', gap: 16, paddingBottom: 24 }}>
      <div style={{ position: 'relative', height: 96 }}>{children}</div>
      {caption ? (
        <div style={{ textAlign: 'center' }}>
          <Hint>{caption}</Hint>
        </div>
      ) : null}
    </div>
  );
}

function ClosedStory({ script, interactive, caption }) {
  const { history, time, state, send } = useHistory(script);
  const live = interactive
    ? {
        onHover: (hot) => send({ form: hot ? 'full' : 'minimal' }),
        onPick: (id) =>
          send({ active: id, workspaces: state.workspaces.map((w) => (w.id === id ? { ...w, urgent: false } : w)) }),
      }
    : {};
  return (
    <Frame caption={caption}>
      <ClosedIsland history={history} time={time} state={state} clock={now.clock} {...live} />
    </Frame>
  );
}

export default {
  title: 'Shell/Closed',
  component: ClosedStory,
  parameters: { isla: { end: 1 } },
};

const still = (state, caption) => ({ args: { script: [{ at: 0, state }], caption } });

export const Minimal = still(states.minimal, 'At rest: the workspace on screen and the time.');
export const Workspaces = still(
  states.workspaces,
  'Hovered: the full strip, the lens on workspace 2, 4 asks for attention, 5 is empty.',
);
export const Media = still(states.media, 'Music playing: the art and the wave slots.');
export const InUse = still(states.inUse, 'The microphone and the camera in use.');
export const MicMuted = still(states.micMuted, 'The camera in use with the microphone muted.');
export const StatusGlyphs = still(states.status, 'Keeping awake and do not disturb.');
export const Busy = still(states.busy, 'Everything at once: the widest rest form.');

// Rest, hover opens the strip, the lens moves to 3 then to the urgent 4,
// music starts, the microphone comes on, it is muted, hover ends.
export const Flow = {
  args: {
    script: [
      { at: 0, state: states.minimal },
      { at: 0.5, state: { form: 'full' } },
      { at: 1.2, state: { active: 3 } },
      { at: 1.8, state: { active: 4, workspaces: workspaces.map((w) => ({ ...w, urgent: false })) } },
      { at: 2.6, state: { form: 'minimal' } },
      { at: 3.2, state: { media: true } },
      { at: 4.0, state: { inUse: ['mic'] } },
      { at: 4.8, state: { micMuted: true } },
    ],
    caption: 'Hover, switch workspace, music, the microphone in use and muted.',
  },
  parameters: { isla: { end: 5.8 } },
};

export const Interactive = {
  args: {
    script: [{ at: 0, state: states.media }],
    interactive: true,
    caption: 'Hover the island for the strip; click a workspace.',
  },
  parameters: { isla: { end: 2 } },
};
