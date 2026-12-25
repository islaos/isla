// The Display page: brightness per monitor over DDC/CI, night light with its warmth and schedule, and the links to the wallpaper and turning monitors off.
import { SegmentedControl } from '../../../kit/controls/SegmentedControl.jsx';
import { Toggle } from '../../../kit/controls/Toggle.jsx';
import { Row } from '../../../kit/rows/Row.jsx';
import { Glyph } from '../../../pill/content/bits.jsx';
import { Group, GroupNote, SettingLine } from '../../parts/Group.jsx';
import { Keycap } from '../../parts/Marks.jsx';
import { SliderRow } from '../../parts/SliderRow.jsx';
import { ErrorLine, LoadingRows } from '../../parts/StateLines.jsx';
import { g } from '../../parts/glyphs-extra.js';
import { monitors } from '../../data/fixtures.js';

function Brightness({ st, act, width }) {
  const load = st.load.display;
  if (load === 'loading') return <LoadingRows label="Asking the monitors" rows={2} height={48} />;
  if (load === 'error')
    return (
      <ErrorLine
        text="Brightness needs ddcutil, which did not answer."
        action={{ label: 'Retry', glyph: g.reload, onPress: () => act.retry('display') }}
      />
    );
  return monitors.map((m, i) => (
    <div key={m.id}>
      <div style={{ display: 'flex', alignItems: 'baseline', gap: 8, padding: '8px 12px 0 48px' }}>
        <span style={{ fontSize: 13, fontWeight: 700 }}>{m.name}</span>
        <span style={{ fontSize: 12, color: 'var(--isla-inkDim)' }}>{m.mode}</span>
      </div>
      <SliderRow
        glyph={g.brightness}
        label={`${m.name} brightness`}
        value={st.display.levels[i]}
        onChange={(v) => act.level(i, v)}
        width={width - 16}
      />
    </div>
  ));
}

// Warmth runs 6500 K (0) to 3200 K (1).
const kelvin = (w) => Math.round((6500 - w * 3300) / 100) * 100;

function Night({ st, act, width }) {
  const d = st.display;
  const on = st.tiles.night;
  return (
    <>
      <SettingLine
        glyph={g.night}
        tint={on ? 'warning' : undefined}
        title="Night light"
        detail={on ? 'On until 07:00' : 'Starts at sunset, 17:48'}
        control={<Toggle checked={on} onChange={() => act.tile('night')} label="Night light" />}
      />
      <div style={{ padding: '0 0 0 36px' }}>
        <SliderRow
          glyph={g.sunny}
          tint="warning"
          label="Warmth"
          value={d.warmth}
          onChange={(warmth) => act.display({ warmth })}
          width={width - 36}
        />
      </div>
      <GroupNote>{`${kelvin(d.warmth)} K. Warmer is easier on the eyes at night.`}</GroupNote>
      <SettingLine
        title="Schedule"
        stacked
        control={
          <SegmentedControl
            label="Night light schedule"
            value={d.schedule}
            onChange={(schedule) => act.display({ schedule })}
            options={[
              { value: 'manual', label: 'Manual' },
              { value: 'sunset', label: 'Sunset to sunrise', glyph: g.weatherSunset },
              { value: 'custom', label: 'Custom' },
            ]}
          />
        }
      />
      {d.schedule === 'sunset' ? (
        <GroupNote glyph={g.mapMarker}>Sunset and sunrise for Harbor City. Change it under Location.</GroupNote>
      ) : null}
      {d.schedule === 'custom' ? <GroupNote glyph={g.timer}>{`From ${d.from} to ${d.to}`}</GroupNote> : null}
    </>
  );
}

export function DisplayPage({ st, act, look, embedded, width = 396 }) {
  return (
    <div style={{ display: 'grid', gap: 12 }}>
      <Group label="Brightness, per monitor over DDC/CI" look={look(0)}>
        <Brightness st={st} act={act} width={width - 16} />
      </Group>
      <Group ring={st.tiles.night ? 'warningTint' : undefined} look={look(1)}>
        <Night st={st} act={act} width={width - 16} />
      </Group>
      <Group look={look(2)}>
        <Row
          title="Wallpaper and theme"
          glyph={g.palette}
          trailing={<Glyph code={g.chevronRight} size={16} color="var(--isla-inkFaint)" />}
          onPress={() => (embedded ? act.page('wallpaper') : act.cpage('wallpaper'))}
        />
        <Row
          title="Turn off monitors"
          glyph={g.monitorOff}
          trailing={<Keycap keys={['Super', 'Shift', 'O']} />}
          onPress={() => act.toast('Monitors off. Move the mouse to wake them', g.monitorOff)}
        />
        {embedded ? null : (
          <Row
            title="More settings"
            detail="Resolution, scale, arrangement"
            glyph={g.appCog}
            trailing={<Glyph code={g.openInNew} size={16} color="var(--isla-inkFaint)" />}
            onPress={() => act.openSettings('displays')}
          />
        )}
      </Group>
    </div>
  );
}
