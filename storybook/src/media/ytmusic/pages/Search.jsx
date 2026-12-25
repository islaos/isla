// Search: recent searches while the field is empty, then filter chips, a top result card with its own Play, and songs, albums and artists; an empty state when nothing matches.
import { Button } from '../../../kit/buttons/Button.jsx';
import { CircleButton } from '../../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../../kit/core/glyphs.js';
import { EmptyState } from '../../../kit/feedback/EmptyState.jsx';
import { Row } from '../../../kit/rows/Row.jsx';
import { albums, tracks } from '../../data/catalog.js';
import { ChipTabs } from '../../parts/ChipTabs.jsx';
import { Cover } from '../../parts/Cover.jsx';
import { mediaGlyphs } from '../../parts/Transport.jsx';
import { searchOf } from '../yt-model.js';
import { Card, ShelfHead } from './Shelf.jsx';
import { Songs } from './Songs.jsx';

const filters = [
  { id: 'all', label: 'All' },
  { id: 'songs', label: 'Songs' },
  { id: 'albums', label: 'Albums' },
  { id: 'artists', label: 'Artists' },
];

function Recent({ state: st, on }) {
  if (!st.recent.length) {
    return (
      <EmptyState
        compact
        glyph={glyphs.search}
        title="Search YouTube Music"
        body="Songs, albums and artists. What you search for stays here."
      />
    );
  }
  return (
    <section aria-label="Recent searches">
      <ShelfHead title="Recent searches" more={{ label: 'Clear', onPress: on.clearRecent }} />
      {st.recent.map((q) => (
        <div key={q} style={{ position: 'relative' }}>
          <Row title={q} glyph={mediaGlyphs.history} density="compact" onPress={() => on.query?.(q)} />
          <span style={{ position: 'absolute', right: 6, top: '50%', transform: 'translateY(-50%)' }}>
            <CircleButton
              glyph={glyphs.close}
              label={`Remove ${q} from recent searches`}
              size={28}
              variant="quiet"
              onPress={() => on.forget?.(q)}
            />
          </span>
        </div>
      ))}
    </section>
  );
}

// The top result: the best hit large, with Play right on it.
function Top({ top, on }) {
  const song = top.song ? tracks[top.song] : null;
  const card = song ? { title: song.title, sub: `Song, ${song.artist}`, cover: albums[song.album].cover } : top;
  const play = () => (song ? on.play?.({ trackId: top.song, context: song.album }) : on.playOpen?.(top.open));
  return (
    <section
      aria-label="Top result"
      style={{
        display: 'flex',
        alignItems: 'center',
        gap: 16,
        padding: 16,
        borderRadius: 16,
        background: 'var(--isla-raised)',
      }}
    >
      <Cover cover={card.cover} size={88} radius={card.round ? 44 : 12} />
      <div style={{ display: 'grid', gap: 2, minWidth: 0, flex: 1 }}>
        <span style={{ fontSize: 12, color: 'var(--isla-inkFaint)' }}>Top result</span>
        <span style={{ fontSize: 22, lineHeight: '28px', fontWeight: 700, color: 'var(--isla-ink)' }}>
          {card.title}
        </span>
        <span style={{ fontSize: 13, color: 'var(--isla-inkDim)' }}>{card.sub}</span>
      </div>
      {song ? null : (
        <Button size="sm" variant="secondary" onPress={() => on.open?.(top.open)}>
          Open
        </Button>
      )}
      <Button size="sm" variant="primary" glyph={glyphs.play} onPress={play}>
        Play
      </Button>
    </section>
  );
}

function Cards({ title, cards, on }) {
  if (!cards.length) return null;
  return (
    <section aria-label={title}>
      <ShelfHead title={title} />
      <div style={{ display: 'flex', gap: 16 }}>
        {cards.slice(0, 4).map((c) => (
          <Card key={c.key} card={c} size={128} on={on} />
        ))}
      </div>
    </section>
  );
}

export function SearchPage({ state: st, time, on = {} }) {
  if (!st.query.trim()) return <Recent state={st} on={on} />;
  const hits = searchOf(st.query);
  const f = st.filter ?? 'all';
  const none = !hits.songs.length && !hits.albums.length && !hits.artists.length;
  return (
    <div style={{ display: 'grid', gap: 24 }}>
      <ChipTabs tabs={filters} value={f} onChange={on.filter} label="Filter results" />
      {none ? (
        <EmptyState
          glyph={glyphs.search}
          title={`Nothing for “${st.query.trim()}”`}
          body="Check the spelling, or search for an artist or an album."
        />
      ) : (
        <>
          {f === 'all' && hits.top ? <Top top={hits.top} on={on} /> : null}
          {(f === 'all' || f === 'songs') && hits.songs.length ? (
            <section aria-label="Songs">
              <ShelfHead title="Songs" />
              <Songs
                state={st}
                time={time}
                ids={f === 'all' ? hits.songs.slice(0, 4) : hits.songs}
                on={on}
                sub={(tr) => `${tr.artist}, ${albums[tr.album].title}`}
              />
            </section>
          ) : null}
          {f === 'all' || f === 'albums' ? <Cards title="Albums" cards={hits.albums} on={on} /> : null}
          {f === 'all' || f === 'artists' ? <Cards title="Artists" cards={hits.artists} on={on} /> : null}
          {f !== 'all' && !hits[f].length ? (
            <EmptyState
              compact
              glyph={glyphs.search}
              title={`No ${f} for “${st.query.trim()}”`}
              body="Try All to see every kind of result."
            />
          ) : null}
        </>
      )}
    </div>
  );
}
