// The Location page: automatic or a city typed in, what it is used for, and the sunset and sunrise it gives night light today.
import { SegmentedControl } from '../../../kit/controls/SegmentedControl.jsx';
import { TextField } from '../../../kit/fields/TextField.jsx';
import { Group, GroupNote, SettingLine, choices } from '../../parts/Group.jsx';
import { ErrorLine, LoadingLine } from '../../parts/StateLines.jsx';
import { g } from '../../parts/glyphs-extra.js';

function Sun({ load, act }) {
  if (load === 'loading')
    return (
      <div style={{ padding: '10px 12px' }}>
        <LoadingLine label="Looking up the city" />
      </div>
    );
  if (load === 'error')
    return (
      <ErrorLine
        text="No city by that name. Try the nearest large town."
        action={{ label: 'Retry', glyph: g.reload, onPress: () => act.retry('location') }}
      />
    );
  return (
    <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 8, padding: '4px 4px 4px' }}>
      {[
        [g.weatherSunset, 'Sunset today', '17:48'],
        [g.sunny, 'Sunrise', '06:12'],
      ].map(([glyph, label, at]) => (
        <SettingLine key={label} glyph={glyph} tint="warning" title={at} detail={label} />
      ))}
    </div>
  );
}

export function LocationPage({ st, act, look }) {
  const p = st.prefs;
  const manual = p.locate === 'manual';
  return (
    <div style={{ display: 'grid', gap: 12 }}>
      <Group look={look(0)}>
        <SettingLine
          glyph={g.mapMarker}
          title="Location"
          detail="For the weather and the sunset of night light"
          control={
            <SegmentedControl
              label="Location"
              value={p.locate}
              onChange={(v) => act.pref('locate', v)}
              options={choices([
                ['auto', 'Automatic'],
                ['manual', 'Manual'],
              ])}
            />
          }
        />
        {manual ? (
          <div style={{ padding: '0 12px 10px 48px' }}>
            <TextField
              value={p.city}
              onChange={(v) => act.pref('city', v)}
              placeholder="City, then Enter"
              label="City"
              glyph={g.search}
              clearable
            />
          </div>
        ) : (
          <GroupNote>Found from the network: Harbor City.</GroupNote>
        )}
      </Group>
      <Group label="Today" look={look(1)}>
        <Sun load={st.load.location} act={act} />
      </Group>
    </div>
  );
}
