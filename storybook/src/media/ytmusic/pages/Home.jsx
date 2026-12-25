// The guide's three pages: Home (mood chips that re-deal the quick picks, Listen again, Quick picks in two columns, Artists for you), Explore (new releases and the chart) and Library (your playlists and liked songs, with an empty state).
import { glyphs } from '../../../kit/core/glyphs.js';
import { EmptyState } from '../../../kit/feedback/EmptyState.jsx';
import { ChipTabs } from '../../parts/ChipTabs.jsx';
import { mediaGlyphs } from '../../parts/Transport.jsx';
import { charts, moods, shelves } from '../yt-model.js';
import { Shelf, ShelfHead } from './Shelf.jsx';
import { Songs } from './Songs.jsx';

const gap = 28;

export function HomePage({ state: st, time, on = {} }) {
  const picks = moods.find((m) => m.id === st.mood) ?? moods[0];
  return (
    <div style={{ display: 'grid', gap }}>
      <ChipTabs
        tabs={moods.map(({ id, label }) => ({ id, label }))}
        value={picks.id}
        onChange={on.mood}
        label="Moods"
      />
      <section aria-label="Quick picks">
        <ShelfHead
          title="Quick picks"
          strap={picks.id === 'all' ? 'Start radio from a song' : `For ${picks.label.toLowerCase()}`}
          more={{ label: 'Play all', onPress: () => on.playAll?.(picks.picks) }}
        />
        <Songs state={st} time={time} ids={picks.picks} on={on} columns={2} label="Quick picks" />
      </section>
      <Shelf shelf={shelves.again} strap="Welcome back" on={on} />
      <Shelf shelf={shelves.artists} on={on} size={128} />
    </div>
  );
}

export function ExplorePage({ state: st, time, on = {} }) {
  return (
    <div style={{ display: 'grid', gap }}>
      <Shelf shelf={shelves.releases} on={on} />
      <section aria-label="Top songs this week">
        <ShelfHead title="Top songs this week" strap="Charts" />
        <Songs state={st} time={time} ids={charts} on={on} numbered sub={(tr) => tr.artist} label="Top songs" />
      </section>
    </div>
  );
}

export function LibraryPage({ state: st, time, on = {} }) {
  return (
    <div style={{ display: 'grid', gap }}>
      <Shelf shelf={shelves.playlists} on={on} />
      <section aria-label="Liked songs">
        <ShelfHead title="Liked songs" strap={`${st.liked.length} ${st.liked.length === 1 ? 'song' : 'songs'}`} />
        {st.liked.length ? (
          <Songs state={st} time={time} ids={st.liked} on={on} context="liked" label="Liked songs" />
        ) : (
          <EmptyState
            compact
            glyph={mediaGlyphs.heart}
            title="Songs you like land here"
            body="Press the heart in the player bar, or right click a song."
            action={{
              label: 'Explore new releases',
              glyph: glyphs.compassOutline,
              onPress: () => on.page?.('explore'),
            }}
          />
        )}
      </section>
    </div>
  );
}
