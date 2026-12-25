// The browse pane's list: heads, a drill hero and rows from browse-items.js in a fading scroller, the keyboard's selection (arrows, Enter, the Menu key), or the pane's loading, empty and error states.
import { CircleButton } from '../../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../../kit/core/glyphs.js';
import { FadeList, ListHead } from '../../parts/FadeList.jsx';
import { TrackRow } from '../../parts/TrackRow.jsx';
import { DrillHero } from './DrillHero.jsx';
import { itemsOf, pickable } from './browse-items.js';
import { PaneState } from './PaneState.jsx';

function rowFor(item, ctx) {
  const { state, time, on, selectedKey } = ctx;
  const current = item.trackId === state.track && !state.nothing && item.group !== 'next';
  const remove =
    item.queued != null ? (
      <CircleButton
        glyph={glyphs.close}
        label={`Remove ${item.title} from the queue`}
        size={28}
        variant="quiet"
        onPress={() => on.unqueue?.(item.queued)}
      />
    ) : null;
  return (
    <TrackRow
      key={item.key}
      title={item.title}
      sub={item.sub}
      meta={item.meta}
      cover={item.cover}
      number={item.number}
      round={item.round}
      current={current}
      playing={state.playing}
      time={time}
      selected={item.key === selectedKey}
      trailing={remove}
      onPress={() => (item.open ? on.open?.(item.open) : item.trackId ? on.play?.(item) : null)}
      onMenu={(e) => on.menu?.(e, item)}
    />
  );
}

// `state`, `time`, `height`; `on` ({play(item), open(target), select(i),
// menu(event, item), unqueue(i), hero: {play, shuffle, save}, retry}).
export function Pane({ state, time, height, on = {} }) {
  if (state.load) return <PaneState kind={state.load} state={state} time={time} height={height} onRetry={on.retry} />;
  const items = itemsOf(state);
  if (!items.length)
    return (
      <PaneState
        kind={state.query ? 'noResults' : 'empty'}
        state={state}
        time={time}
        height={height}
        onRetry={on.retry}
      />
    );
  const picks = pickable(items);
  const selectedKey = picks[state.selected]?.key;
  const onKeyDown = (e) => {
    const step = { ArrowDown: 1, ArrowUp: -1 }[e.key];
    if (step) {
      e.preventDefault();
      on.select?.(Math.max(0, Math.min(picks.length - 1, state.selected + step)));
    } else if (e.key === 'Enter' && picks[state.selected]) {
      const item = picks[state.selected];
      item.open ? on.open?.(item.open) : on.play?.(item);
    }
  };
  const ctx = { state, time, on, selectedKey };
  const hero = items.find((it) => it.hero);
  const contextPlays = hero && state.context === hero.context && state.playing;
  const label = state.drill ? hero?.title : state.query ? `Results for ${state.query}` : 'Library';
  return (
    <FadeList height={height} label={label} onKeyDown={onKeyDown}>
      {items.map((item) =>
        item.hero ? (
          <DrillHero
            key={item.key}
            item={item}
            playing={contextPlays}
            saved={state.saved?.includes(item.title)}
            onPlay={() => on.hero?.play(item)}
            onShuffle={() => on.hero?.shuffle(item)}
            onSave={() => on.hero?.save(item)}
          />
        ) : item.head ? (
          <ListHead key={item.key}>{item.head}</ListHead>
        ) : (
          <div key={item.key} style={{ opacity: item.faint ? 'var(--isla-faintRow)' : 1 }}>
            {rowFor(item, ctx)}
          </div>
        ),
      )}
    </FadeList>
  );
}
