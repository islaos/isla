// An app's icon: its glyph in ink (the hub's mono style) or on a rounded tile in its tone (the launcher and the island's app header), with a running dot and a badge.
import { Glyph } from '../../pill/content/bits.jsx';
import { avatarTones } from './Avatar.jsx';

// mono: AppGrid.qml's 20 px icon colourised to ink (an 18 px glyph when
// the icon theme lacks one); tile: the gestures mock's app tile (radius
// size * 0.28, glyph size * 0.56 in the tone's ink), proposed for the
// launcher rows and the app header. The running dot: AppGrid.qml, 4 px
// inkDim, 5 above the bottom of a 32 px button.
export const appIconSpec = { tileRadius: 0.28, tileGlyph: 0.56, monoGlyph: 0.62, dot: 4 };

// `app` ({name, glyph, tone}: tone an index into the avatar tones),
// `size`, `variant` ('mono' or 'tile'), `running`, `badge` (a node at the
// top right). Decorative unless `label` is set.
export function AppIcon({ app, size = 32, variant = 'tile', running = false, badge, label, style }) {
  const tone = avatarTones[(app.tone ?? 0) % avatarTones.length];
  const tile = variant === 'tile';
  return (
    <span
      role={label ? 'img' : undefined}
      aria-label={label}
      aria-hidden={label ? undefined : true}
      data-app={app.id ?? app.name}
      style={{ position: 'relative', display: 'inline-flex', width: size, height: size, flex: 'none', ...style }}
    >
      <span
        style={{
          width: '100%',
          height: '100%',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          borderRadius: tile ? Math.round(size * appIconSpec.tileRadius) : 0,
          background: tile ? tone.bg : 'transparent',
        }}
      >
        <Glyph
          code={app.glyph}
          size={Math.round(size * (tile ? appIconSpec.tileGlyph : appIconSpec.monoGlyph))}
          color={tile ? tone.ink : 'var(--isla-ink)'}
        />
      </span>
      {running ? (
        <span
          style={{
            position: 'absolute',
            left: '50%',
            bottom: -7,
            width: 4,
            height: 4,
            marginLeft: -2,
            borderRadius: 2,
            background: 'var(--isla-inkDim)',
          }}
        />
      ) : null}
      {badge ? <span style={{ position: 'absolute', top: -6, right: -8 }}>{badge}</span> : null}
    </span>
  );
}
