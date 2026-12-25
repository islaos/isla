// An opened album, playlist or artist: a header with the cover (round for an artist), the kind, a 28 px title, its facts, Play, Shuffle and Save, then the songs and, for an artist, the albums.
import { Button } from '../../../kit/buttons/Button.jsx';
import { glyphs } from '../../../kit/core/glyphs.js';
import { EmptyState } from '../../../kit/feedback/EmptyState.jsx';
import { albums, artists, factsOf, playlists } from '../../data/catalog.js';
import { Cover } from '../../parts/Cover.jsx';
import { mediaGlyphs } from '../../parts/Transport.jsx';
import { shelves, songsOf } from '../yt-model.js';
import { Shelf, ShelfHead } from './Shelf.jsx';
import { Songs } from './Songs.jsx';

const coverSize = 168;

// The header's words for an open target.
function headOf(open, ids) {
  if (open.kind === 'artist') {
    const a = artists[open.id];
    return { kind: 'Artist', title: a.name, facts: a.listeners, cover: albums[a.albums[0]].cover, round: true };
  }
  const c = open.kind === 'album' ? albums[open.id] : playlists[open.id];
  const by = open.kind === 'album' ? `${c.artist}, ${c.year}` : 'You';
  return { kind: c.kind, title: c.title, facts: `${by}. ${factsOf(ids)}`, cover: c.cover };
}

function Header({ head, playing, saved, empty, on }) {
  return (
    <header style={{ display: 'flex', alignItems: 'flex-end', gap: 24 }}>
      <Cover
        cover={head.cover}
        size={coverSize}
        radius={head.round ? coverSize / 2 : 16}
        style={{ boxShadow: '0 12px 30px var(--isla-shadow)' }}
      />
      <div style={{ display: 'grid', gap: 4, minWidth: 0, paddingBottom: 4 }}>
        <span style={{ fontSize: 12, color: 'var(--isla-inkFaint)' }}>{head.kind}</span>
        <h1
          style={{
            margin: 0,
            fontSize: 28,
            lineHeight: '34px',
            fontWeight: 700,
            color: 'var(--isla-ink)',
            whiteSpace: 'nowrap',
            overflow: 'hidden',
            textOverflow: 'ellipsis',
          }}
        >
          {head.title}
        </h1>
        <span style={{ fontSize: 13, color: 'var(--isla-inkDim)' }}>{head.facts}</span>
        <div style={{ display: 'flex', gap: 8, marginTop: 12 }}>
          <Button
            variant="primary"
            size="sm"
            glyph={playing ? glyphs.pause : glyphs.play}
            onPress={on.play}
            disabled={empty}
          >
            {playing ? 'Pause' : 'Play'}
          </Button>
          <Button variant="secondary" size="sm" glyph={glyphs.shuffle} onPress={on.shuffle} disabled={empty}>
            Shuffle
          </Button>
          {head.kind === 'Artist' ? (
            <Button variant="secondary" size="sm" glyph={saved ? glyphs.check : glyphs.plus} onPress={on.save}>
              {saved ? 'Following' : 'Follow'}
            </Button>
          ) : head.title === 'Liked Songs' ? null : (
            <Button
              variant="secondary"
              size="sm"
              glyph={saved ? mediaGlyphs.heartFilled : mediaGlyphs.heart}
              onPress={on.save}
            >
              {saved ? 'In your library' : 'Save'}
            </Button>
          )}
        </div>
      </div>
    </header>
  );
}

// `state` with `open` ({kind, id}); `time`; `on` the page handlers.
export function CollectionPage({ state: st, time, on = {} }) {
  const open = st.open;
  const ids = songsOf(open, st.liked);
  const head = headOf(open, ids);
  const context = open.kind === 'artist' ? artists[open.id].albums[0] : open.id;
  const playing = st.context === context && st.playing && !st.nothing;
  const saved = (st.saved ?? []).includes(head.title);
  const hero = {
    play: () => on.hero?.play({ context, first: ids[0] }),
    shuffle: () => on.hero?.shuffle({ context, first: ids[Math.floor(ids.length / 2)] }),
    save: () => on.hero?.save({ title: head.title, kind: head.kind }),
  };
  const artistShelf =
    open.kind === 'artist'
      ? {
          title: 'Albums and singles',
          cards: shelves.releases.cards
            .concat(shelves.again.cards)
            .filter(
              (c, i, all) => albums[c.open.id]?.artist === open.id && all.findIndex((x) => x.key === c.key) === i,
            ),
        }
      : null;
  return (
    <div style={{ display: 'grid', gap: 24 }}>
      <Header head={head} playing={playing} saved={saved} empty={!ids.length} on={hero} />
      {ids.length ? (
        <section aria-label={open.kind === 'artist' ? 'Top songs' : 'Songs'}>
          {open.kind === 'artist' ? <ShelfHead title="Top songs" /> : null}
          <Songs
            state={st}
            time={time}
            ids={ids}
            on={on}
            context={context}
            numbered={open.kind === 'album'}
            sub={open.kind === 'album' ? () => null : (tr) => `${tr.artist}, ${albums[tr.album].title}`}
          />
        </section>
      ) : (
        <EmptyState
          compact
          glyph={mediaGlyphs.heart}
          title="No liked songs yet"
          body="Press the heart in the player bar and the song lands here."
        />
      )}
      {artistShelf?.cards.length ? <Shelf shelf={artistShelf} on={on} /> : null}
    </div>
  );
}
