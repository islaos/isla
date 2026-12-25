// The player with nothing to play: a quiet empty state that points at the two ways in, search and Liked Songs, instead of a dead transport.
import { Button } from '../../../kit/buttons/Button.jsx';
import { glyphs } from '../../../kit/core/glyphs.js';
import { mediaGlyphs } from '../../parts/Transport.jsx';
import { Glyph } from '../../../pill/content/bits.jsx';

// `on` ({search, playLiked}).
export function Idle({ on = {} }) {
  return (
    <div style={{ position: 'absolute', inset: 0, display: 'grid', placeItems: 'center' }}>
      <div style={{ display: 'grid', justifyItems: 'center', gap: 10, textAlign: 'center', maxWidth: 360 }}>
        <span
          style={{
            width: 48,
            height: 48,
            borderRadius: 24,
            background: 'var(--isla-fill)',
            display: 'grid',
            placeItems: 'center',
          }}
        >
          <Glyph code={glyphs.music} size={22} color="var(--isla-inkDim)" />
        </span>
        <div style={{ display: 'grid', gap: 2 }}>
          <h2 style={{ margin: 0, fontSize: 16, fontWeight: 700, lineHeight: '22px' }}>Nothing playing</h2>
          <p style={{ margin: 0, fontSize: 13, color: 'var(--isla-inkDim)', lineHeight: '18px' }}>
            Start something here, or from Spotify on any of your devices.
          </p>
        </div>
        <div style={{ display: 'flex', gap: 8 }}>
          <Button size="sm" variant="primary" glyph={mediaGlyphs.heart} onPress={on.playLiked}>
            Play Liked Songs
          </Button>
          <Button size="sm" variant="secondary" glyph={glyphs.search} onPress={on.search}>
            Search
          </Button>
        </div>
      </div>
    </div>
  );
}
