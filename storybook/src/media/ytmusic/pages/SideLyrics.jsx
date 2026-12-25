// The side panel's lyrics: the Spotify lyrics column at the panel's size (16 px on 26 px lines), synced and seekable, with a faint hint under it, or an empty state when the song has none.
import { EmptyState } from '../../../kit/feedback/EmptyState.jsx';
import { lyrics } from '../../data/lyrics.js';
import { mediaGlyphs } from '../../parts/Transport.jsx';
import { Lines } from '../../spotify/lyrics/Lyrics.jsx';
import { elapsedAt } from '../../spotify/spotify-model.js';
import { ytSpec } from '../yt-model.js';

const sideSpec = {
  line: ytSpec.lyrics.line,
  gap: 8,
  text: ytSpec.lyrics.text,
  weight: 600,
  anchor: 120,
  follow: 0.4,
  fade: 48,
  padX: 8,
};

export function SideLyrics({ state: st, time, on = {} }) {
  const lines = lyrics[st.track];
  if (!lines) {
    return (
      <EmptyState
        compact
        glyph={mediaGlyphs.lyrics}
        title="No lyrics for this song"
        body="Lyrics show here when the song has them."
      />
    );
  }
  return (
    <>
      <div style={{ position: 'absolute', inset: '0 0 28px 0' }}>
        <Lines lines={lines} elapsed={elapsedAt(st, time)} onSeek={on.seek} spec={sideSpec} />
      </div>
      <div style={{ position: 'absolute', left: 8, bottom: 4, fontSize: 12, color: 'var(--isla-inkFaint)' }}>
        Synced lyrics. Press a line to play from it.
      </div>
    </>
  );
}
