// The browse view (browse/BrowseView.qml): search on top, the library's chips (or the search filters, or a back row inside an album), the pane, and the mini player, each revealed in turn as the island grows.
import { CircleButton } from '../../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../../kit/core/glyphs.js';
import { SearchField } from '../../../kit/fields/TextField.jsx';
import { changesOf } from '../../../pill/motion/deck.js';
import { Section } from '../../../shell/hub/parts/Section.jsx';
import { ChipTabs } from '../../parts/ChipTabs.jsx';
import { spotifySpec } from '../spotify-model.js';
import { searchFilters } from './browse-items.js';
import { MiniPlayer } from './MiniPlayer.jsx';
import { Pane } from './Pane.jsx';

const s = spotifySpec;
const delays = { field: 90, tabs: 130, pane: 170, mini: 210 };

const tabsOf = (state) => [
  { id: 'home', label: 'Home' },
  { id: 'playlists', label: 'Playlists' },
  { id: 'liked', label: 'Liked' },
  { id: 'recent', label: 'Recent' },
  { id: 'queue', label: 'Queue', count: state.queue.length || undefined },
];

const backName = { home: 'Home', playlists: 'Playlists', liked: 'Liked', recent: 'Recent', queue: 'Queue' };

// Under the field: the drill's back row, the search filters, or the tabs.
function Lead({ state, on }) {
  if (state.drill) {
    const to = state.drill.back
      ? state.drill.back.title
      : state.query
        ? `results for “${state.query}”`
        : backName[state.tab];
    return (
      <div style={{ display: 'flex', alignItems: 'center', gap: 6, height: 30 }}>
        <CircleButton glyph={glyphs.back} label={`Back to ${to}`} size={30} variant="quiet" onPress={on.back} />
        <span
          style={{
            fontSize: 13,
            color: 'var(--isla-inkDim)',
            whiteSpace: 'nowrap',
            overflow: 'hidden',
            textOverflow: 'ellipsis',
          }}
        >
          Back to {to}
        </span>
      </div>
    );
  }
  if (state.query)
    return <ChipTabs tabs={searchFilters} value={state.filter ?? 'all'} onChange={on.filter} label="Show" />;
  return <ChipTabs tabs={tabsOf(state)} value={state.tab} onChange={on.tab} label="Library" />;
}

// `history`, `time`, `state`; `width` the body's; `on` the handlers
// ({query, tab, filter, back, close, open, play, select, menu, unqueue,
// hero, retry, mini: {open, toggle, next}}); `autoFocus` the field.
export function Browse({ history, time, state, width, on = {}, autoFocus }) {
  const open = changesOf(history, (st) => st.view === 'browse');
  const left = (width - s.width) / 2;
  const pane = s.browse.pane;
  const fieldKeys = (e) => {
    if (e.key === 'ArrowDown')
      (e.preventDefault(),
        on.select?.(0),
        e.currentTarget.closest('[data-browse]')?.querySelector('[role=listbox]')?.focus());
    if (e.key === 'Escape' && !state.query) (e.preventDefault(), on.close?.());
  };
  return (
    <div data-browse style={{ position: 'absolute', top: 0, left, width: s.width, height: s.browse.height }}>
      <Section
        changes={open}
        time={time}
        delay={delays.field}
        x={10}
        y={10}
        width={s.width - 20}
        height={36}
        origin="top"
        fromScale={0.97}
      >
        <div style={{ display: 'flex', gap: 8 }}>
          <div style={{ flex: 1 }}>
            <SearchField
              value={state.query}
              onChange={on.query}
              placeholder="Songs, artists or albums"
              label="Search Spotify"
              autoFocus={autoFocus}
              onKeyDown={fieldKeys}
            />
          </div>
          <CircleButton
            glyph={glyphs.chevronDown}
            label="Back to the player"
            size={36}
            variant="quiet"
            onPress={on.close}
          />
        </div>
      </Section>
      <Section
        changes={open}
        time={time}
        delay={delays.tabs}
        x={10}
        y={54}
        width={s.width - 20}
        height={30}
        origin="left"
        fromScale={0.97}
      >
        <Lead state={state} on={on} />
      </Section>
      <Section
        changes={open}
        time={time}
        delay={delays.pane}
        x={pane.x}
        y={pane.y}
        width={pane.w}
        height={pane.h}
        origin="top"
        fromScale={0.98}
      >
        <Pane state={state} time={time} height={pane.h} on={on} />
      </Section>
      <Section
        changes={open}
        time={time}
        delay={delays.mini}
        x={s.browse.mini.x}
        y={s.browse.mini.y}
        width={s.browse.mini.w}
        height={s.browse.mini.h}
        origin="bottom"
        fromScale={0.97}
      >
        <MiniPlayer state={state} time={time} on={on.mini} />
      </Section>
    </div>
  );
}
