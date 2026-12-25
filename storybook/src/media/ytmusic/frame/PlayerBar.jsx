// The floating player bar (player-bar.css): 72 tall, 16 px corners, the 48 px cover and the song (one button that opens the now playing page), the 40 px transport with the ink disc, the seek groove at most 420 wide, then like, up next and lyrics.
import { CircleButton } from '../../../kit/buttons/CircleButton.jsx';
import { FocusRing, StateFills, bare } from '../../../kit/core/Layers.jsx';
import { glyphs } from '../../../kit/core/glyphs.js';
import { usePressable } from '../../../kit/core/use-press.js';
import { Glyph } from '../../../pill/content/bits.jsx';
import { coverOf, tracks } from '../../data/catalog.js';
import { Cover } from '../../parts/Cover.jsx';
import { LikeButton } from '../../parts/LikeButton.jsx';
import { Scrubber } from '../../parts/Scrubber.jsx';
import { PlayButton, mediaGlyphs } from '../../parts/Transport.jsx';
import { elapsedAt } from '../../spotify/spotify-model.js';
import { ytSpec } from '../yt-model.js';

function Song({ state: st, onPress }) {
  const b = ytSpec.bar;
  const tr = tracks[st.track];
  const { handlers, look } = usePressable({ disabled: st.nothing }, 'row');
  const open = st.page === 'player';
  return (
    <button
      type="button"
      disabled={st.nothing}
      aria-label={
        st.nothing ? 'Nothing playing' : open ? 'Close now playing' : `Open now playing, ${tr.title} by ${tr.artist}`
      }
      aria-expanded={st.nothing ? undefined : open}
      onClick={onPress}
      {...handlers}
      style={{
        ...bare,
        position: 'relative',
        width: 248,
        flex: 'none',
        display: 'flex',
        alignItems: 'center',
        gap: 12,
        padding: 6,
        borderRadius: 12,
        transform: `scale(${look.scale})`,
        textAlign: 'left',
      }}
    >
      <StateFills hover={look.hover} press={look.press} radius={12} />
      <FocusRing level={look.focus} radius={12} offset={-1} />
      {st.nothing ? (
        <span
          style={{
            width: b.cover,
            height: b.cover,
            borderRadius: b.coverRadius,
            border: '1.5px dashed var(--isla-line)',
            boxSizing: 'border-box',
            flex: 'none',
          }}
        />
      ) : (
        <Cover cover={coverOf(st.track)} size={b.cover} radius={b.coverRadius} />
      )}
      <span style={{ position: 'relative', minWidth: 0, display: 'grid', gap: 2, flex: '0 1 auto' }}>
        <span
          style={{
            fontSize: 14,
            fontWeight: 600,
            color: st.nothing ? 'var(--isla-inkDim)' : 'var(--isla-ink)',
            whiteSpace: 'nowrap',
            overflow: 'hidden',
            textOverflow: 'ellipsis',
          }}
        >
          {st.nothing ? 'Nothing playing' : tr.title}
        </span>
        <span
          style={{
            fontSize: 12.5,
            color: 'var(--isla-inkDim)',
            whiteSpace: 'nowrap',
            overflow: 'hidden',
            textOverflow: 'ellipsis',
          }}
        >
          {st.nothing ? 'Pick a song to start' : tr.artist}
        </span>
      </span>
      {st.nothing ? null : (
        <Glyph
          code={glyphs.chevronDown}
          size={16}
          color="var(--isla-inkFaint)"
          style={{ position: 'relative', flex: 'none', transform: `rotate(${open ? 0 : 180}deg)` }}
        />
      )}
    </button>
  );
}

// `state`, `time`; `on` ({toggle, previous, next, seek, like, open,
// panel(id)}); `forced` ({scrub}) pins the groove's pointer.
export function PlayerBar({ state: st, time, on = {}, forced }) {
  const b = ytSpec.bar;
  const tr = tracks[st.track];
  const off = st.nothing;
  const panelOn = (id) => st.page === 'player' && st.panel === id;
  return (
    <div
      role="region"
      aria-label="Player"
      style={{
        position: 'absolute',
        left: ytSpec.gap,
        right: ytSpec.gap,
        top: b.y,
        height: b.h,
        boxSizing: 'border-box',
        padding: '0 12px 0 6px',
        borderRadius: b.r,
        background: 'var(--isla-raised)',
        boxShadow: '0 6px 18px var(--isla-shadow)',
        display: 'flex',
        alignItems: 'center',
        gap: 16,
      }}
    >
      <Song state={st} onPress={on.open} />
      <div role="group" aria-label="Playback" style={{ display: 'flex', alignItems: 'center', gap: 6, flex: 'none' }}>
        <CircleButton
          glyph={glyphs.previous}
          label="Previous"
          size={b.skip}
          variant="quiet"
          onPress={on.previous}
          disabled={off}
        />
        <PlayButton playing={st.playing && !off} onPress={on.toggle} size={b.play} disabled={off} />
        <CircleButton glyph={glyphs.next} label="Next" size={b.skip} variant="quiet" onPress={on.next} disabled={off} />
      </div>
      <div
        style={{
          flex: 1,
          maxWidth: b.scrub,
          minWidth: 0,
          opacity: off ? 0.4 : 1,
          pointerEvents: off ? 'none' : undefined,
        }}
      >
        <Scrubber
          elapsed={off ? 0 : elapsedAt(st, time)}
          length={tr?.length ?? 1}
          onSeek={on.seek}
          forced={forced?.scrub}
        />
      </div>
      <div style={{ display: 'flex', alignItems: 'center', gap: 4, marginLeft: 'auto', flex: 'none' }}>
        {off ? null : <LikeButton liked={st.liked.includes(st.track)} onPress={on.like} size={32} />}
        <CircleButton
          glyph={mediaGlyphs.queue}
          label={panelOn('next') ? 'Up next, open' : 'Up next'}
          size={32}
          variant={panelOn('next') ? 'toggled' : 'quiet'}
          onPress={() => on.panel?.('next')}
          disabled={off}
        />
        <CircleButton
          glyph={mediaGlyphs.lyrics}
          label={panelOn('lyrics') ? 'Lyrics, open' : 'Lyrics'}
          size={32}
          variant={panelOn('lyrics') ? 'toggled' : 'quiet'}
          onPress={() => on.panel?.('lyrics')}
          disabled={off}
        />
      </div>
    </div>
  );
}
