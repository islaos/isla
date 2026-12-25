// A list of songs as kit-shaped media rows: the playing one lit with its equalizer, right click for the song menu, in one or two columns.
import { clockOf, coverOf, tracks } from '../../data/catalog.js';
import { TrackRow } from '../../parts/TrackRow.jsx';

// `ids` song ids; `context` what playing one starts (an album or
// playlist id, else the song's album); `numbered` leads with 1, 2, 3;
// `columns`; `sub` (track) => the second line; `queued` true marks the
// rows as queue rows (index carried for "Remove from queue").
export function Songs({
  state: st,
  time,
  ids,
  on = {},
  context,
  numbered = false,
  columns = 1,
  sub,
  queued = false,
  label = 'Songs',
}) {
  return (
    <div
      role="listbox"
      aria-label={label}
      style={{ display: 'grid', gridTemplateColumns: `repeat(${columns}, minmax(0, 1fr))`, columnGap: 16 }}
    >
      {ids.map((id, i) => {
        const tr = tracks[id];
        const current = !st.nothing && st.track === id && !queued;
        const item = { trackId: id, context: context ?? tr.album, ...(queued ? { queued: i } : {}) };
        return (
          <TrackRow
            key={`${id}-${i}`}
            title={tr.title}
            sub={sub ? sub(tr) : tr.artist}
            meta={clockOf(tr.length)}
            cover={numbered ? undefined : coverOf(id)}
            number={numbered ? i + 1 : undefined}
            current={current}
            playing={st.playing}
            time={time}
            onPress={() => on.play?.(item)}
            onMenu={on.menu ? (e) => on.menu(e, item) : undefined}
          />
        );
      })}
    </div>
  );
}
