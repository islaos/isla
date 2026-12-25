// The Sound page: the output and input with their pick lists and levels, then each app's volume with the chip that routes it to an output.
import { Row } from '../../../kit/rows/Row.jsx';
import { Glyph } from '../../../pill/content/bits.jsx';
import { Group, GroupNote } from '../../parts/Group.jsx';
import { RowLead } from '../../parts/Marks.jsx';
import { SliderRow } from '../../parts/SliderRow.jsx';
import { g } from '../../parts/glyphs-extra.js';
import { inputs, outputs } from '../../data/fixtures.js';

// DeviceGroup.qml: the device row opens a pick list (rows 48, an accent
// check on the current one); the level under it.
function DevicePick({ kind, list, current, st, act }) {
  const open = st.sound.pick === kind;
  const dev = list.find((d) => d.id === current) ?? list[0];
  return (
    <>
      <Row
        title={dev.name}
        detail={kind === 'output' ? 'Output' : 'Input'}
        leading={<RowLead glyph={dev.glyph} tint="accent" />}
        trailing={
          list.length > 1 ? (
            <Glyph code={open ? g.chevronUp : g.chevronDown} size={16} color="var(--isla-inkFaint)" />
          ) : null
        }
        aria-expanded={open}
        onPress={list.length > 1 ? () => act.pick(kind) : undefined}
      />
      {open ? (
        <div
          role="listbox"
          aria-label={`${kind === 'output' ? 'Output' : 'Input'} device`}
          style={{ margin: '0 8px 8px 40px', borderRadius: 14, background: 'var(--isla-fill)', padding: 4 }}
        >
          {list.map((d) => (
            <Row
              key={d.id}
              density="compact"
              role="option"
              aria-selected={d.id === current}
              title={d.name}
              glyph={d.glyph}
              trailing={d.id === current ? <Glyph code={g.check} size={16} color="var(--isla-accent)" /> : null}
              onPress={kind === 'output' ? () => act.output(d.id, d.name) : undefined}
            />
          ))}
        </div>
      ) : null}
    </>
  );
}

// LevelMeter.qml: 4 px, `success`, under the input.
function LevelMeter({ level }) {
  return (
    <div
      aria-hidden="true"
      style={{
        margin: '0 12px 10px 48px',
        height: 4,
        borderRadius: 2,
        background: 'var(--isla-fill)',
        overflow: 'hidden',
      }}
    >
      <div
        style={{
          width: '100%',
          height: '100%',
          background: 'var(--isla-success)',
          transform: `scaleX(${level})`,
          transformOrigin: 'left',
        }}
      />
    </div>
  );
}

// RouteChip.qml: 28 tall, r14, speaker 14, the output's name 12, swap 14;
// accent tint when the app plays somewhere other than the default.
function RouteChip({ app, st }) {
  const out = outputs.find((o) => o.id === app.output);
  const moved = app.output !== st.sound.output;
  return (
    <span
      style={{
        height: 28,
        padding: '0 10px',
        borderRadius: 14,
        display: 'inline-flex',
        alignItems: 'center',
        gap: 6,
        fontSize: 12,
        background: moved ? 'var(--isla-accentTint)' : 'var(--isla-fill)',
        color: moved ? 'var(--isla-accent)' : 'var(--isla-inkDim)',
        whiteSpace: 'nowrap',
      }}
    >
      <Glyph code={out.glyph} size={14} color="currentColor" />
      {out.name}
    </span>
  );
}

export function SoundPage({ st, time, act, look, width = 396 }) {
  const level = st.sound.micLevel * (0.6 + 0.4 * Math.abs(Math.sin(time * 5.5)));
  const apps = st.load.sound === 'empty' ? [] : st.sound.apps;
  return (
    <div style={{ display: 'grid', gap: 12 }}>
      <Group label="Output" look={look(0)}>
        <DevicePick kind="output" list={outputs} current={st.sound.output} st={st} act={act} />
        <SliderRow
          glyph={st.muted ? g.volumeOff : g.volumeHigh}
          label="Output volume"
          value={st.muted ? 0 : st.volume}
          onChange={act.volume}
          onMute={act.mute}
          muteLabel={st.muted ? 'Unmute' : 'Mute'}
          width={width - 16}
        />
      </Group>
      <Group label="Input" look={look(1)}>
        <DevicePick kind="input" list={inputs} current={st.sound.input} st={st} act={act} />
        <LevelMeter level={st.micMuted ? 0 : level} />
      </Group>
      <Group label="Apps" look={look(2)}>
        {apps.length ? (
          apps.map((a) => (
            <div key={a.id}>
              <div style={{ display: 'flex', alignItems: 'center', gap: 12, padding: '6px 12px 0' }}>
                <Glyph code={a.glyph} size={20} color="var(--isla-ink)" />
                <span style={{ flex: 1, fontSize: 14, fontWeight: 700 }}>{a.name}</span>
                <RouteChip app={a} st={st} />
              </div>
              <SliderRow
                glyph={g.volumeMedium}
                label={`${a.name} volume`}
                value={a.volume}
                onChange={(v) => act.appVolume(a.id, v)}
                width={width - 16}
              />
            </div>
          ))
        ) : (
          <GroupNote glyph={g.volumeOff}>Apps that play sound show here.</GroupNote>
        )}
      </Group>
    </div>
  );
}
