// The Control center's front page: In use, the nine quick toggle tiles in a roving grid with right click menus, and the volume and brightness sliders.
import { useRef } from 'react';
import { Group } from '../parts/Group.jsx';
import { ControlTile } from '../parts/ControlTile.jsx';
import { SliderRow } from '../parts/SliderRow.jsx';
import { g } from '../parts/glyphs-extra.js';
import { outputs } from '../data/fixtures.js';
import { tileStep, tilesOf } from './control-model.js';
import { InUseGroup } from './InUseGroup.jsx';

// Arrow keys walk the 3 x 3 grid (proposed; today Tab visits all 15
// targets). The tile's switch holds the roving tab stop; Right from a
// tile with a chevron lands on the chevron first.
function gridKeys(tiles, st, grid) {
  const focusAt = (i, part = 'main') =>
    grid.current?.querySelector(`[data-tile="${tiles[i].key}"][data-part="${part}"]`)?.focus();
  return (i, part) => ({
    'data-tile': tiles[i].key,
    'data-part': part,
    tabIndex: (st.focusTile ?? 0) === i && part === 'main' ? 0 : -1,
    onKeyDown: (e) => {
      if (e.key === 'ArrowRight' && part === 'main' && tiles[i].page)
        return (e.preventDefault(), focusAt(i, 'chevron'));
      if (e.key === 'ArrowLeft' && part === 'chevron') return (e.preventDefault(), focusAt(i));
      const next = tileStep(i, e.key, tiles.length);
      if (next !== i || e.key === 'Home' || e.key === 'End') (e.preventDefault(), focusAt(next));
    },
  });
}

export function TileGrid({ st, act, look }) {
  const grid = useRef(null);
  const tiles = tilesOf(st);
  const keysOf = gridKeys(tiles, st, grid);
  return (
    <div
      ref={grid}
      role="group"
      aria-label="Quick settings"
      style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: 8, ...look }}
    >
      {tiles.map((tile, i) => (
        <ControlTile
          key={tile.key}
          tile={tile}
          onToggle={() => act.tile(tile.key)}
          onDetail={tile.page ? () => act.cpage(tile.page) : undefined}
          onMenu={act.menu('tile', tile.key)}
          keys={{ main: keysOf(i, 'main'), chevron: keysOf(i, 'chevron') }}
          forced={st.focus === `tile:${tile.key}` ? { main: { focus: true } } : undefined}
        />
      ))}
    </div>
  );
}

// `st`, `act`, `look(i)` the groups' stagger.
export function FrontPage({ st, act, look }) {
  const sink = outputs.find((o) => o.id === st.sound.output);
  const volGlyph =
    st.muted || st.volume === 0
      ? g.volumeOff
      : st.volume < 0.34
        ? g.volumeLow
        : st.volume < 0.67
          ? g.volumeMedium
          : g.volumeHigh;
  const lead = st.uses.length ? 1 : 0;
  return (
    <div style={{ display: 'grid', gap: 12 }}>
      <InUseGroup uses={st.uses} muted={st.micMuted} onMute={act.micMute} look={look(0)} />
      <TileGrid st={st} act={act} look={look(lead)} />
      <Group look={look(lead + 1)} style={{ padding: '8px 0' }}>
        <SliderRow
          glyph={volGlyph}
          label="Volume"
          value={st.muted ? 0 : st.volume}
          onChange={act.volume}
          onMute={act.mute}
          muteLabel={st.muted ? 'Unmute' : 'Mute'}
          link={{ text: sink?.name, onPress: () => act.cpage('sound') }}
          width={396}
        />
        <SliderRow
          glyph={g.brightness}
          label="Brightness, every monitor"
          value={st.brightness}
          onChange={act.brightness}
          link={{ text: 'Display', onPress: () => act.cpage('display') }}
          width={396}
        />
      </Group>
    </div>
  );
}
