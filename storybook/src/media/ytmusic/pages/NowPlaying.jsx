// The now playing page (now-playing.css), audio only: the cover large over its own blurred light with the song under it, and the side panel's chips (Up next, Lyrics, Related) over the list.
import { Toggle } from '../../../kit/controls/Toggle.jsx';
import { albums, artists, coverOf, playlists, tracks } from '../../data/catalog.js';
import { ChipTabs } from '../../parts/ChipTabs.jsx';
import { Cover, glowOf } from '../../parts/Cover.jsx';
import { TrackRow } from '../../parts/TrackRow.jsx';
import { ytSpec } from '../yt-model.js';
import { SideLyrics } from './SideLyrics.jsx';
import { Songs } from './Songs.jsx';

const panels = [
  { id: 'next', label: 'Up next' },
  { id: 'lyrics', label: 'Lyrics' },
  { id: 'related', label: 'Related' },
];

const contextIds = (st) =>
  albums[st.context]?.tracks.map((t) => t.id) ??
  (st.context === 'liked' ? st.liked : playlists[st.context]?.trackIds) ?? [st.track];
const contextTitle = (st) => albums[st.context]?.title ?? playlists[st.context]?.title ?? tracks[st.track].title;

function Label({ children }) {
  return <div style={{ padding: '14px 8px 4px', fontSize: 12, color: 'var(--isla-inkFaint)' }}>{children}</div>;
}

function UpNext({ state: st, time, on }) {
  const ids = contextIds(st);
  const rest = ids.slice(ids.indexOf(st.track) + 1, ids.indexOf(st.track) + 5);
  return (
    <div>
      <Label>Playing from {contextTitle(st)}</Label>
      <Songs state={st} time={time} ids={[st.track]} on={on} context={st.context} label="Now playing" />
      {st.queue.length ? (
        <>
          <Label>Next in your queue</Label>
          <Songs state={st} time={time} ids={st.queue} on={on} queued label="Your queue" />
        </>
      ) : null}
      {rest.length ? (
        <>
          <Label>Next from {contextTitle(st)}</Label>
          <Songs state={st} time={time} ids={rest} on={on} context={st.context} label="Next from the album" />
        </>
      ) : null}
      <div style={{ display: 'flex', alignItems: 'center', gap: 12, padding: '16px 8px 8px' }}>
        <div style={{ flex: 1, display: 'grid', gap: 2 }}>
          <span style={{ fontSize: 14, fontWeight: 600, color: 'var(--isla-ink)' }}>Autoplay</span>
          <span style={{ fontSize: 12, color: 'var(--isla-inkFaint)' }}>Similar songs play when the queue ends</span>
        </div>
        <Toggle checked={st.autoplay} onChange={on.autoplay} label="Autoplay" />
      </div>
    </div>
  );
}

function Related({ state: st, on }) {
  const own = tracks[st.track].artist;
  const others = Object.keys(artists).filter((n) => n !== own);
  return (
    <div>
      <Label>You might also like</Label>
      {others.map((n) => (
        <TrackRow
          key={n}
          title={n}
          sub={artists[n].listeners}
          cover={albums[artists[n].albums[0]].cover}
          round
          onPress={() => on.open?.({ kind: 'artist', id: n })}
        />
      ))}
      <Label>More from {own}</Label>
      {artists[own].albums.concat(artists[own].singles).map((id) => (
        <TrackRow
          key={id}
          title={albums[id].title}
          sub={`${albums[id].kind}, ${albums[id].year}`}
          cover={albums[id].cover}
          onPress={() => on.open?.({ kind: 'album', id })}
        />
      ))}
    </div>
  );
}

function Stage({ state: st }) {
  const p = ytSpec.playing;
  const tr = tracks[st.track];
  const cover = coverOf(st.track);
  return (
    <div
      style={{ position: 'relative', flex: 1, display: 'grid', placeItems: 'center', alignContent: 'center', gap: 20 }}
    >
      <span
        aria-hidden="true"
        style={{
          position: 'absolute',
          width: p.cover,
          height: p.cover,
          borderRadius: '50%',
          background: glowOf(cover),
          filter: 'blur(60px)',
          opacity: p.glow,
        }}
      />
      <Cover
        cover={cover}
        size={p.cover}
        radius={p.coverRadius}
        style={{ boxShadow: '0 18px 40px var(--isla-shadow)' }}
      />
      <div style={{ position: 'relative', display: 'grid', gap: 4, textAlign: 'center', width: p.cover }}>
        <span style={{ fontSize: 22, lineHeight: '28px', fontWeight: 700, color: 'var(--isla-ink)' }}>{tr.title}</span>
        <span style={{ fontSize: 14, color: 'var(--isla-inkDim)' }}>
          {tr.artist}, {albums[tr.album].title}
        </span>
      </div>
    </div>
  );
}

// `state`, `time`; `on` the page handlers plus panel(id) and autoplay().
export function NowPlayingPage({ state: st, time, on = {}, height = ytSpec.content.h }) {
  const p = ytSpec.playing;
  return (
    <div style={{ display: 'flex', gap: 24, height }}>
      <Stage state={st} />
      <aside
        aria-label="Up next, lyrics and related"
        style={{ width: p.panel, flex: 'none', display: 'flex', flexDirection: 'column', minHeight: 0 }}
      >
        <div style={{ height: 44, display: 'flex', alignItems: 'center', flex: 'none' }}>
          <ChipTabs tabs={panels} value={st.panel} onChange={on.panel} label="Side panel" />
        </div>
        <div
          role="tabpanel"
          aria-label={panels.find((x) => x.id === st.panel)?.label}
          style={{ position: 'relative', flex: 1, minHeight: 0, overflow: st.panel === 'lyrics' ? 'hidden' : 'auto' }}
        >
          {st.panel === 'lyrics' ? (
            <SideLyrics state={st} time={time} on={on} />
          ) : st.panel === 'related' ? (
            <Related state={st} on={on} />
          ) : (
            <UpNext state={st} time={time} on={on} />
          )}
        </div>
      </aside>
    </div>
  );
}
