// The YouTube Music window inside the island: the guide, the search pill with Back, the page (revealed fresh on every change of page) and the floating player bar.
import { CircleButton } from '../../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../../kit/core/glyphs.js';
import { EmptyState } from '../../../kit/feedback/EmptyState.jsx';
import { SearchField } from '../../../kit/fields/TextField.jsx';
import { changesOf } from '../../../pill/motion/deck.js';
import { revealAt } from '../../../pill/motion/tween.js';
import { Skeleton } from '../../parts/Skeleton.jsx';
import { CollectionPage } from '../pages/Collection.jsx';
import { ExplorePage, HomePage, LibraryPage } from '../pages/Home.jsx';
import { NowPlayingPage } from '../pages/NowPlaying.jsx';
import { SearchPage } from '../pages/Search.jsx';
import { pageKey, ytSpec } from '../yt-model.js';
import { Guide } from './Guide.jsx';
import { PlayerBar } from './PlayerBar.jsx';

const loadStates = {
  error: {
    glyph: glyphs.alert,
    tone: 'danger',
    title: 'YouTube Music did not load',
    body: 'Something went wrong on the way. Your queue is safe.',
    retry: true,
  },
  offline: {
    glyph: glyphs.wifiOff,
    title: 'You are offline',
    body: 'Isla reconnects on its own when the network is back.',
  },
};

function Body({ state: st, time, on }) {
  if (st.load === 'loading')
    return <Skeleton time={time} rows={7} art={40} rowHeight={56} label="Loading YouTube Music" />;
  const fail = loadStates[st.load];
  if (fail)
    return (
      <EmptyState
        glyph={fail.glyph}
        tone={fail.tone}
        title={fail.title}
        body={fail.body}
        action={fail.retry ? { label: 'Try again', glyph: glyphs.reload, onPress: on.retry } : undefined}
      />
    );
  const Page =
    {
      home: HomePage,
      explore: ExplorePage,
      library: LibraryPage,
      search: SearchPage,
      open: CollectionPage,
      player: NowPlayingPage,
    }[st.page] ?? HomePage;
  return <Page state={st} time={time} on={on} />;
}

function TopBar({ state: st, on }) {
  return (
    <div
      style={{
        position: 'absolute',
        left: ytSpec.content.x,
        top: 10,
        height: 36,
        display: 'flex',
        alignItems: 'center',
        gap: 8,
      }}
    >
      {st.back ? (
        <CircleButton glyph={glyphs.chevronLeft} label="Back" size={36} variant="default" onPress={on.back} />
      ) : null}
      <div style={{ width: ytSpec.search.w }}>
        <SearchField
          value={st.query}
          onChange={on.query}
          placeholder="Search songs, albums, artists"
          label="Search YouTube Music"
        />
      </div>
    </div>
  );
}

export function Window({ history, time, state: st, act }) {
  const c = ytSpec.content;
  const k = revealAt(
    changesOf(history, (s) => pageKey(s) === pageKey(st)),
    time,
    { inDuration: 220, outDuration: 1 },
  );
  const player = st.page === 'player';
  return (
    <div style={{ position: 'absolute', left: 0, top: 0, width: ytSpec.width, height: ytSpec.height }}>
      <Guide state={st} on={act} />
      <TopBar state={st} on={act} />
      <main
        aria-label={player ? 'Now playing' : 'YouTube Music'}
        style={{
          position: 'absolute',
          left: c.x,
          top: c.y,
          width: c.w,
          height: c.h,
          overflow: player ? 'hidden' : 'auto',
          boxSizing: 'border-box',
          padding: player ? `0 ${c.padX}px` : `8px ${c.padX}px 24px`,
          maskImage: player ? undefined : 'linear-gradient(#000 calc(100% - 28px), transparent)',
        }}
      >
        <div style={{ opacity: k, transform: `translateY(${(1 - k) * 8}px)` }}>
          <Body state={st} time={time} on={act} />
        </div>
      </main>
      <PlayerBar state={st} time={time} on={act.bar} forced={act.forced} />
    </div>
  );
}
