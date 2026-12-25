// The browse pane when it has no rows to show: row-shaped skeletons while loading, and one glyph disc, title, hint and action for empty, no results, error and offline.
import { Button } from '../../../kit/buttons/Button.jsx';
import { EmptyState } from '../../../kit/feedback/EmptyState.jsx';
import { glyphs } from '../../../kit/core/glyphs.js';
import { Skeleton } from '../../parts/Skeleton.jsx';
import { mediaGlyphs } from '../../parts/Transport.jsx';

// Words for each state; the empty one follows the tab it is on.
function wordsOf(kind, state) {
  if (kind === 'noResults')
    return {
      glyph: glyphs.search,
      title: `Nothing for “${state.query}”`,
      body: 'Check the spelling, or try an artist or album name.',
    };
  if (kind === 'error')
    return {
      glyph: glyphs.alert,
      title: 'Spotify did not answer',
      body: 'Your library is still here. Try again in a moment.',
      action: 'Try again',
      tone: 'danger',
    };
  if (kind === 'offline')
    return {
      glyph: glyphs.wifiOff,
      title: 'You are offline',
      body: 'Search and your library come back when the connection does.',
    };
  const empty = {
    liked: {
      glyph: mediaGlyphs.heart,
      title: 'No liked songs yet',
      body: 'Tap the heart beside a song and it lands here.',
    },
    queue: { glyph: mediaGlyphs.queue, title: 'Nothing queued', body: 'Right click a song and choose Add to queue.' },
    recent: { glyph: glyphs.music, title: 'Nothing played yet', body: 'What you play shows here, newest first.' },
    playlists: {
      glyph: glyphs.playlist,
      title: 'No playlists yet',
      body: 'Playlists you make or save in Spotify show here.',
    },
  };
  return (
    empty[state.tab] ?? {
      glyph: glyphs.music,
      title: 'Your library is empty',
      body: 'Search for an artist, album or song to start.',
    }
  );
}

// `kind` ('loading', 'empty', 'noResults', 'error', 'offline'); `state`;
// `time`; `height`; `onRetry`.
export function PaneState({ kind, state, time, height, onRetry }) {
  if (kind === 'loading') {
    const round = state.drill?.kind === 'artist';
    return (
      <div style={{ height, overflow: 'hidden' }}>
        <Skeleton time={time} rows={6} art={state.drill ? 0 : 32} round={round} label="Loading your library" />
      </div>
    );
  }
  const w = wordsOf(kind, state);
  const action = w.action ? (
    <Button size="sm" variant="secondary" glyph={glyphs.reload} onPress={onRetry}>
      {w.action}
    </Button>
  ) : null;
  return (
    <div style={{ height, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
      <EmptyState glyph={w.glyph} title={w.title} body={w.body} action={action} tone={w.tone ?? 'neutral'} />
    </div>
  );
}
