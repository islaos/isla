// The now playing view (player/NowPlaying.qml): title, like, byline and device, the lyric strip, the seek row and the transport with its shortcuts and volume, over the cover's aura.
import { CircleButton } from '../../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../../kit/core/glyphs.js';
import { prefersReducedMotion } from '../../../kit/core/use-track.js';
import { useIslaTheme } from '../../../theme/IslaTheme.jsx';
import { albums, tracks } from '../../data/catalog.js';
import { lyrics, lineAt } from '../../data/lyrics.js';
import { glowOf } from '../../parts/Cover.jsx';
import { LikeButton } from '../../parts/LikeButton.jsx';
import { Scrubber } from '../../parts/Scrubber.jsx';
import { Transport, mediaGlyphs } from '../../parts/Transport.jsx';
import { elapsedAt, spotifySpec } from '../spotify-model.js';
import { Volume } from './Volume.jsx';

export const playerSpec = {
  padX: 20,
  textX: 108,
  title: 18,
  titleLine: 24,
  byline: 13,
  heart: 28,
  chip: 24,
  strip: 15,
  scrubY: 100,
  scrubYStrip: 138,
};

function Aura({ cover }) {
  const { variant } = useIslaTheme();
  const glow = glowOf(cover);
  return (
    <div
      aria-hidden="true"
      style={{
        position: 'absolute',
        left: -120,
        top: -140,
        width: 420,
        height: 360,
        background: `radial-gradient(closest-side, ${glow}, transparent)`,
        opacity: variant === 'dark' ? 0.26 : 0.18,
        pointerEvents: 'none',
      }}
    />
  );
}

function Head({ track, album, liked, on }) {
  const p = playerSpec;
  return (
    <div style={{ position: 'absolute', left: p.textX, right: p.padX, top: 22, display: 'grid', gap: 4 }}>
      <div style={{ display: 'flex', alignItems: 'center', gap: 6, minWidth: 0 }}>
        <h2
          style={{
            margin: 0,
            fontSize: p.title,
            lineHeight: `${p.titleLine}px`,
            fontWeight: 700,
            whiteSpace: 'nowrap',
            overflow: 'hidden',
            textOverflow: 'ellipsis',
            letterSpacing: -0.2,
          }}
        >
          {track.title}
        </h2>
        <LikeButton liked={liked} onPress={on.like} size={playerSpec.heart} />
        <span style={{ flex: 1 }} />
        <span
          style={{
            height: p.chip,
            padding: '0 10px',
            borderRadius: p.chip / 2,
            background: 'var(--isla-fill)',
            display: 'inline-flex',
            alignItems: 'center',
            gap: 6,
            fontSize: 12,
            color: 'var(--isla-inkDim)',
            flex: 'none',
          }}
        >
          <span
            aria-hidden="true"
            style={{ width: 6, height: 6, borderRadius: 3, background: 'var(--isla-success)' }}
          />
          This computer
        </span>
      </div>
      <div
        style={{
          fontSize: p.byline,
          color: 'var(--isla-inkDim)',
          whiteSpace: 'nowrap',
          overflow: 'hidden',
          textOverflow: 'ellipsis',
        }}
      >
        <button type="button" onClick={on.artist} style={{ all: 'unset', cursor: 'pointer', color: 'var(--isla-ink)' }}>
          {track.artist}
        </button>
        <span style={{ color: 'var(--isla-inkFaint)' }}> · </span>
        <button type="button" onClick={on.album} style={{ all: 'unset', cursor: 'pointer' }}>
          {album.title}
        </button>
      </div>
    </div>
  );
}

// The current lyric line, one line high, dim past and future dropped.
function Strip({ trackId, elapsed, onOpen }) {
  const lines = lyrics[trackId];
  const i = lines ? lineAt(lines, elapsed) : -1;
  const text = !lines ? 'No lyrics for this song' : i < 0 || !lines[i].text ? '· · ·' : lines[i].text;
  // A new line rolls up 14 px over 300 ms OutCubic, timed from the song.
  const age = i < 0 || prefersReducedMotion() ? 1 : Math.min(1, (elapsed - lines[i].at) / 0.3);
  const k = 1 - (1 - age) ** 3;
  return (
    <button
      type="button"
      onClick={onOpen}
      aria-label={`Lyrics: ${text}. Open lyrics`}
      style={{
        all: 'unset',
        cursor: 'pointer',
        position: 'absolute',
        left: playerSpec.padX,
        right: playerSpec.padX,
        top: 100,
        height: 26,
        display: 'flex',
        alignItems: 'center',
        gap: 8,
        fontSize: playerSpec.strip,
        fontWeight: 700,
        color: lines ? 'var(--isla-ink)' : 'var(--isla-inkFaint)',
      }}
    >
      <span
        key={i}
        style={{
          transform: `translateY(${(1 - k) * 14}px)`,
          opacity: k,
          whiteSpace: 'nowrap',
          overflow: 'hidden',
          textOverflow: 'ellipsis',
        }}
      >
        {text}
      </span>
    </button>
  );
}

// `state` and `time`; `on` the handlers ({toggle, previous, next, shuffle,
// repeat, like, seek, volume, mute, lyrics, queue, search, artist, album});
// `forced` ({scrub: {hover}}) for still stories.
export function Player({ state, time, on = {}, forced = {} }) {
  const p = playerSpec;
  const track = tracks[state.track];
  const album = albums[track.album];
  const elapsed = elapsedAt(state, time);
  const scrubY = state.strip ? p.scrubYStrip : p.scrubY;
  return (
    <div style={{ position: 'absolute', inset: 0 }}>
      <Aura cover={album.cover} />
      <Head track={track} album={album} liked={state.liked.includes(state.track)} on={on} />
      {state.strip ? <Strip trackId={state.track} elapsed={elapsed} onOpen={on.lyrics} /> : null}
      <div style={{ position: 'absolute', left: p.padX - 6, right: p.padX - 6, top: scrubY }}>
        <Scrubber
          elapsed={elapsed}
          length={track.length}
          onSeek={on.seek}
          forced={forced.scrub}
          label={`Seek in ${track.title}`}
        />
      </div>
      <div
        style={{
          position: 'absolute',
          left: p.padX,
          right: p.padX,
          top: scrubY + 28,
          height: 52,
          display: 'flex',
          alignItems: 'center',
        }}
      >
        <div style={{ flex: 1, display: 'flex', gap: 4 }}>
          <CircleButton glyph={glyphs.search} label="Search" size={36} variant="quiet" onPress={on.search} />
          <CircleButton glyph={mediaGlyphs.queue} label="Queue" size={36} variant="quiet" onPress={on.queue} />
          <CircleButton glyph={mediaGlyphs.lyrics} label="Lyrics" size={36} variant="quiet" onPress={on.lyrics} />
        </div>
        <Transport state={state} on={on} />
        <div style={{ flex: 1, display: 'flex', justifyContent: 'flex-end' }}>
          <Volume value={state.volume} muted={state.muted} onChange={on.volume} onMute={on.mute} />
        </div>
      </div>
    </div>
  );
}

export const playerHeight = (state) => (state.strip ? spotifySpec.player.strip : spotifySpec.player.height);
