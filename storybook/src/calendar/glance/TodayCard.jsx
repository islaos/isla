// The calendar card the glance opens into: the day tile and what is left today, the day's rows on a box with the now line between past and coming, and its empty, loading and offline states.
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { RowPlaceholder } from '../../kit/feedback/Spinner.jsx';
import { Glyph } from '../../pill/content/bits.jsx';
import { eventsOn, fullDateOf, timeText } from '../data/time.js';
import { DayTile } from '../parts/DayTile.jsx';
import { CardRow, cardRowSpec } from './CardRow.jsx';

// calendar-final SPEC (card): 420 wide, radius 34, padding 16 12 12;
// header 50; the list box on `fill`, radius 22, padding 6, rows 2 apart;
// a status strip 46 high, radius 23, above the box when it has news.
export const cardSpec = {
  width: 420,
  radius: 34,
  pad: [16, 12, 12],
  header: 50,
  gap: 12,
  box: { radius: 22, pad: 6, gap: 2 },
  strip: 46,
  maxRows: 6,
};

const rowsShown = (list) => Math.min(cardSpec.maxRows, Math.max(list.length, 1));

// The card's height for a state, so the island sizes to it.
export function cardHeight(st, list) {
  const s = cardSpec;
  const rows = st.load === 'loading' ? 3 : st.load === 'empty' ? 2 : rowsShown(list);
  const box = s.box.pad * 2 + rows * cardRowSpec.height + (rows - 1) * s.box.gap;
  const strip = st.load === 'offline' ? s.strip + s.gap : 0;
  return s.pad[0] + s.header + s.gap + strip + box + s.pad[2];
}

function Header({ list, minutes, load, onOpenApp }) {
  const left = list.filter((e) => e.allDay || e.end > minutes).length;
  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: 12, height: cardSpec.header, padding: '0 4px' }}>
      <DayTile offset={0} />
      <div style={{ flex: 1, minWidth: 0 }}>
        <h2 style={{ margin: 0, fontSize: 17, fontWeight: 700, lineHeight: '22px' }}>{fullDateOf(0)}</h2>
        <div style={{ fontSize: 12, color: 'var(--isla-inkDim)' }}>
          {load === 'loading' ? 'Getting today' : left ? `${left} of ${list.length} events left` : 'Nothing left today'}
        </div>
      </div>
      <CircleButton glyph={glyphs.openInNew} label="Open Calendar" size={34} variant="quiet" onPress={onOpenApp} />
    </div>
  );
}

function Strip() {
  return (
    <div
      role="status"
      style={{
        display: 'flex',
        alignItems: 'center',
        gap: 10,
        height: cardSpec.strip,
        borderRadius: cardSpec.strip / 2,
        padding: '0 16px',
        background: 'var(--isla-warningTint)',
      }}
    >
      <Glyph code={glyphs.wifiOff} size={16} color="var(--isla-warning)" />
      <span style={{ flex: 1, fontSize: 13, fontWeight: 600 }}>Offline. Showing what was synced at 09:58.</span>
    </div>
  );
}

function EmptyDay({ next }) {
  return (
    <div
      style={{
        height: 2 * cardRowSpec.height + cardSpec.box.gap,
        display: 'grid',
        alignContent: 'center',
        justifyItems: 'center',
        gap: 4,
        textAlign: 'center',
      }}
    >
      <span style={{ fontSize: 15, fontWeight: 700 }}>Day free</span>
      <span style={{ fontSize: 12, color: 'var(--isla-inkDim)' }}>
        {next ? `Next: ${next.title}, tomorrow at ${timeText(next.start)}` : 'Nothing in the next 7 days'}
      </span>
    </div>
  );
}

// The now line between the last past row and the first coming one.
function Rows({ list, minutes, act }) {
  const shown = list.slice(0, cardSpec.maxRows);
  const cut = shown.findIndex((e) => !e.allDay && e.end > minutes);
  return shown.map((e, i) => (
    <div key={e.id} role="listitem" style={{ position: 'relative' }}>
      {i === cut && i > 0 ? (
        <span
          aria-hidden="true"
          style={{
            position: 'absolute',
            left: 8,
            right: 8,
            top: -2,
            height: 2,
            background: 'var(--isla-danger)',
            borderRadius: 1,
            zIndex: 1,
          }}
        >
          <span
            style={{
              position: 'absolute',
              left: -4,
              top: -3,
              width: 8,
              height: 8,
              borderRadius: 4,
              background: 'var(--isla-danger)',
            }}
          />
        </span>
      ) : null}
      <CardRow
        event={e}
        minutes={minutes}
        onOpen={() => act.open?.(e)}
        onJoin={() => act.join?.(e)}
        onMenu={(ev) => act.menu?.(ev, e)}
      />
    </div>
  ));
}

// `state` ({load, minutes}), `events`, `act` ({open, join, menu, openApp}).
export function TodayCard({ state, events, act = {} }) {
  const s = cardSpec;
  const minutes = state.minutes;
  const list = state.load === 'empty' ? [] : eventsOn(events, 0);
  const next = eventsOn(events, 1).find((e) => !e.allDay);
  return (
    <div
      style={{
        width: s.width,
        padding: `${s.pad[0]}px ${s.pad[1]}px ${s.pad[2]}px`,
        boxSizing: 'border-box',
        display: 'grid',
        gap: s.gap,
      }}
    >
      <Header list={list} minutes={minutes} load={state.load} onOpenApp={act.openApp} />
      {state.load === 'offline' ? <Strip /> : null}
      <div
        role="list"
        aria-label="Today"
        aria-busy={state.load === 'loading' || undefined}
        style={{
          background: 'var(--isla-fill)',
          borderRadius: s.box.radius,
          padding: s.box.pad,
          display: 'grid',
          gap: s.box.gap,
        }}
      >
        {state.load === 'loading'
          ? [0, 1, 2].map((i) => (
              <RowPlaceholder key={i} height={cardRowSpec.height} lead={0} lines={[0.5 - i * 0.08, 0]} />
            ))
          : null}
        {state.load === 'empty' ? <EmptyDay next={next} /> : null}
        {state.load !== 'loading' && state.load !== 'empty' ? <Rows list={list} minutes={minutes} act={act} /> : null}
      </div>
    </div>
  );
}
