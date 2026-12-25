// Kit/EmptyState stories: full and compact empty states, an error with a retry, and the Note line.
import { glyphs } from '../core/glyphs.js';
import { Group, OnSheet, Stage } from '../core/Specimen.jsx';
import { EmptyState, Note } from './EmptyState.jsx';

export default {
  title: 'Kit/EmptyState',
  component: EmptyState,
  parameters: { isla: { end: 1, timeline: false } },
};

export const Kinds = {
  render: () => (
    <Stage width={920}>
      <Group align="flex-start">
        <OnSheet width={280}>
          <EmptyState
            glyph={glyphs.bellOff}
            title="All caught up"
            body="New notifications land here and in the island."
          />
        </OnSheet>
        <OnSheet width={280}>
          <EmptyState
            glyph={glyphs.bluetooth}
            title="No devices yet"
            body="Put your headphones in pairing mode to see them here."
            action={{ label: 'Scan again', glyph: glyphs.reload }}
          />
        </OnSheet>
        <OnSheet width={280}>
          <EmptyState
            tone="danger"
            glyph={glyphs.wifiOff}
            title="Could not load"
            body="You are offline. Messages sync when the connection is back."
            action={{ label: 'Try again', glyph: glyphs.reload }}
          />
        </OnSheet>
      </Group>
      <Group align="flex-start">
        <OnSheet width={280}>
          <EmptyState compact glyph={glyphs.search} title="No apps match" body="Try a shorter name." />
        </OnSheet>
        <OnSheet width={280}>
          <Note>Nothing copied yet. What you copy shows up here.</Note>
        </OnSheet>
      </Group>
    </Stage>
  ),
};
