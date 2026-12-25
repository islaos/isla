// The front page's In use group: who holds the microphone, the camera or the screen, ringed in attention, with Mute on the microphone row.
import { Button } from '../../kit/buttons/Button.jsx';
import { Glyph } from '../../pill/content/bits.jsx';
import { Group } from '../parts/Group.jsx';
import { g } from '../parts/glyphs-extra.js';

// InUseGroup.qml: a 1 px attentionTint ring, caption "In use"; UseRow
// 52 tall, the glyph tinted per kind, "Since 13:52" under the line.
const kinds = {
  mic: { glyph: g.microphone, tint: 'attention', line: (app) => `${app} is using the microphone` },
  camera: { glyph: g.camera, tint: 'success', line: (app) => `${app} is using the camera` },
  screen: { glyph: g.capture, tint: 'accent', line: (app) => `${app} is sharing your screen` },
};

function UseRow({ use, muted, onMute }) {
  const k = kinds[use.kind];
  return (
    <div
      style={{
        minHeight: 52,
        display: 'flex',
        alignItems: 'center',
        gap: 12,
        padding: '6px 8px 6px 12px',
        boxSizing: 'border-box',
      }}
    >
      <span aria-hidden="true" style={{ width: 24, display: 'flex', justifyContent: 'center' }}>
        <Glyph code={muted ? g.microphoneOff : k.glyph} size={20} color={`var(--isla-${muted ? 'inkDim' : k.tint})`} />
      </span>
      <span style={{ flex: 1, minWidth: 0, display: 'grid', gap: 2 }}>
        <span style={{ fontSize: 14, fontWeight: 700, color: 'var(--isla-ink)' }}>{k.line(use.app)}</span>
        <span style={{ fontSize: 12, color: 'var(--isla-inkDim)' }}>
          {muted ? 'Muted, it hears nothing' : `Since ${use.since}`}
        </span>
      </span>
      {use.kind === 'mic' ? (
        <Button
          variant={muted ? 'primary' : 'secondary'}
          size="sm"
          glyph={muted ? g.microphone : g.microphoneOff}
          aria-pressed={muted}
          onPress={onMute}
        >
          {muted ? 'Unmute' : 'Mute'}
        </Button>
      ) : null}
    </div>
  );
}

export function InUseGroup({ uses, muted, onMute, look }) {
  if (!uses.length) return null;
  return (
    <Group label="In use" ring="attentionTint" look={look}>
      {uses.map((u) => (
        <UseRow key={u.kind} use={u} muted={muted} onMute={onMute} />
      ))}
    </Group>
  );
}
