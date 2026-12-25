// A notification's picture: the sender's face (or the app's glyph on a tile) with the app's mark ringed in the island at its lower right.
import { AppIcon } from '../../kit/identity/AppIcon.jsx';
import { Avatar } from '../../kit/identity/Avatar.jsx';
import { noteApps, notes } from '../data/notes.js';

// AppMark.qml: 20 at notice scale 1, radius 7, 4 px past the picture's
// corner (NotificationView.qml:147-148); ringed 2 px in the surface under
// it (proposed, so it reads as a badge and not a second picture).
export function NoteFace({ id, size = 40, ring = 'var(--isla-sheet)' }) {
  const n = notes[id];
  const app = noteApps[n.app];
  const mark = Math.round(size * 0.45);
  return (
    <span style={{ position: 'relative', width: size, height: size, flex: 'none', display: 'block' }}>
      {n.face ? (
        <Avatar name={n.face} size={size} ring={ring} />
      ) : (
        <Avatar name={n.from} glyph={n.glyph} size={size} shape="square" ring={ring} />
      )}
      {n.face ? (
        <span
          style={{
            position: 'absolute',
            right: -4,
            bottom: -4,
            borderRadius: Math.round(mark * 0.32),
            boxShadow: `0 0 0 2px ${ring}`,
            display: 'block',
            lineHeight: 0,
          }}
        >
          <AppIcon app={app} size={mark} />
        </span>
      ) : null}
    </span>
  );
}
