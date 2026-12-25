// Apps/Calendar/Glance stories: the next event in the pill, the hub tile, and today's card with its loading, empty, offline and join-soon states.
import { Sheet } from '../../kit/surface/Surface.jsx';
import { HubTile } from '../../shell/hub/parts/GlanceTiles.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { Hint } from '../../kit/core/Specimen.jsx';
import { CalendarStory, still } from '../CalendarStory.jsx';

export default {
  title: 'Apps/Calendar/Glance',
  component: CalendarStory,
  parameters: { isla: { end: 1 } },
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

export const Pill = still(
  { view: 'rest' },
  "The glance in the pill: the next event's calendar dot, its title and how soon, sized to its words.",
  140,
);
export const PillNow = still({ view: 'rest', minutes: 11 * 60 + 12 }, 'During the event the "when" reads Now.', 140);

const tiles = [
  { id: 'calendar', title: 'Calendar', detail: 'Review in 18 min', glyph: 0xf00ed, tone: 0 },
  { id: 'weather', title: 'Weather', detail: '21 degrees, clear', glyph: glyphs.cloudy, tone: 2 },
  { id: 'timer', title: 'Timer', detail: '04:12 left', glyph: glyphs.timer, tone: 4 },
];

// The hub's calendar tile beside two neighbours, as the hub draws it.
export const HubTileStory = {
  name: 'Hub tile',
  render: () => (
    <div style={{ display: 'grid', gap: 14, justifyItems: 'center', padding: 24 }}>
      <Sheet width={560}>
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: 8 }}>
          {tiles.map((g) => (
            <HubTile key={g.id} glance={g} width="100%" onOpen={() => {}} />
          ))}
        </div>
      </Sheet>
      <Hint>The hub tile names the next event and how soon, the same words as the pill.</Hint>
    </div>
  ),
};

export const Card = still(
  { view: 'card' },
  "Today's card: the day tile, how many are left, past events dimmed and the now line between past and coming.",
);
export const JoinSoon = still(
  { view: 'card', minutes: 10 * 60 + 52 },
  'Ten minutes before a call its row grows a Join pill.',
);
export const Loading = still(
  { view: 'card', load: 'loading' },
  'Syncing: placeholder rows where the events will land, no spinner over the card.',
);
export const Empty = still({ view: 'card', load: 'empty' }, 'A free day says so, and points at the next event.');
export const Offline = still(
  { view: 'card', load: 'offline' },
  'Offline: a warning strip says how old the events are; the list stays.',
);
