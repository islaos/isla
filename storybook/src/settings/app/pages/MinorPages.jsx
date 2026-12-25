// The short Settings pages: Appearance (scheme and themes), Features (searchable, new ones first), Focus (its empty state) and Lock and idle.
import { Button } from '../../../kit/buttons/Button.jsx';
import { SegmentedControl } from '../../../kit/controls/SegmentedControl.jsx';
import { Toggle } from '../../../kit/controls/Toggle.jsx';
import { EmptyState } from '../../../kit/feedback/EmptyState.jsx';
import { TextField } from '../../../kit/fields/TextField.jsx';
import { Row } from '../../../kit/rows/Row.jsx';
import { Group, SettingLine, choices } from '../../parts/Group.jsx';
import { Swatch } from '../../parts/Marks.jsx';
import { EmptyGroup } from '../../parts/StateLines.jsx';
import { g } from '../../parts/glyphs-extra.js';
import { features } from '../../data/fixtures.js';

const themes = {
  light: [
    ['paper', 'Paper', 'raisedHigh', 'accent'],
    ['sand', 'Sand', 'raised', 'warning'],
  ],
  dark: [
    ['harbor', 'Harbor', 'sheet', 'accent'],
    ['moss', 'Moss', 'sheet', 'success'],
  ],
};

function ThemePick({ side, value, act }) {
  const key = side === 'light' ? 'lightTheme' : 'darkTheme';
  return themes[side].map(([id, name, ground, accent]) => (
    <Row
      key={id}
      title={name}
      selected={value === id}
      marked={value === id}
      leading={
        <span style={{ width: 28, display: 'flex', justifyContent: 'center' }}>
          <Swatch ground={ground} accent={accent} />
        </span>
      }
      onPress={() => act.pref(key, id)}
      role="radio"
      aria-checked={value === id}
    />
  ));
}

export function AppearancePage({ st, act, look }) {
  const p = st.prefs;
  return (
    <div style={{ display: 'grid', gap: 12 }}>
      <Group look={look(0)}>
        <SettingLine
          glyph={g.themeLightDark}
          title="Appearance"
          detail="Automatic follows sunset and sunrise"
          control={
            <SegmentedControl
              label="Appearance"
              value={p.scheme}
              onChange={(v) => act.pref('scheme', v)}
              options={choices([
                ['auto', 'Automatic'],
                ['light', 'Light'],
                ['dark', 'Dark'],
              ])}
            />
          }
        />
      </Group>
      <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 12 }}>
        <Group label="Light theme" look={look(1)} role="radiogroup" aria-label="Light theme">
          <ThemePick side="light" value={p.lightTheme} act={act} />
        </Group>
        <Group label="Dark theme" look={look(2)} role="radiogroup" aria-label="Dark theme">
          <ThemePick side="dark" value={p.darkTheme} act={act} />
        </Group>
      </div>
      <div style={{ ...look(3) }}>
        <Button
          variant="quiet"
          size="sm"
          glyph={g.folder}
          onPress={() => act.toast('Opened ~/.config/isla/themes', g.folder)}
        >
          Open themes folder
        </Button>
      </div>
    </div>
  );
}

export function FeaturesPage({ st, act, look }) {
  const q = st.prefs.featureQuery.trim().toLowerCase();
  const hits = features.filter((f) => !q || `${f.title} ${f.detail}`.toLowerCase().includes(q));
  const fresh = hits.filter((f) => f.fresh);
  const rest = hits.filter((f) => !f.fresh);
  const row = (f) => (
    <Row
      key={f.id}
      title={f.title}
      detail={f.detail}
      glyph={g.star}
      trailing={
        f.fresh ? (
          <span
            style={{
              fontSize: 11,
              fontWeight: 700,
              padding: '2px 8px',
              borderRadius: 10,
              background: 'var(--isla-accentTint)',
              color: 'var(--isla-accent)',
            }}
          >
            New
          </span>
        ) : null
      }
    />
  );
  return (
    <div style={{ display: 'grid', gap: 12 }}>
      <div style={look(0)}>
        <TextField
          value={st.prefs.featureQuery}
          onChange={(v) => act.pref('featureQuery', v)}
          placeholder="Search features"
          label="Search features"
          glyph={g.search}
          clearable
        />
      </div>
      {fresh.length ? (
        <Group label="New since you last looked" look={look(1)}>
          {fresh.map(row)}
        </Group>
      ) : null}
      {rest.length ? (
        <Group label="Everything else" look={look(2)}>
          {rest.map(row)}
        </Group>
      ) : null}
      {!hits.length ? (
        <Group look={look(1)}>
          <EmptyGroup
            glyph={g.search}
            title={`Nothing matches "${st.prefs.featureQuery}"`}
            body="Try one word, like clipboard or night."
          />
        </Group>
      ) : null}
    </div>
  );
}

export function FocusPage({ look }) {
  return (
    <Group look={look(0)}>
      <EmptyState
        glyph={g.focus}
        title="Focus isn't set up on this computer"
        body="Turn on modules.isla.focus in its NixOS config, then switch."
      />
    </Group>
  );
}

export function LockIdlePage({ st, act, look }) {
  const p = st.prefs;
  const seg = (key, label, list) => (
    <SegmentedControl label={label} value={p[key]} onChange={(v) => act.pref(key, v)} options={choices(list)} />
  );
  return (
    <div style={{ display: 'grid', gap: 12 }}>
      <Group label="When idle" look={look(0)}>
        <SettingLine
          glyph={g.lock}
          title="Lock after"
          detail="With no input"
          control={seg('lockAfter', 'Lock after', ['2 min', '5 min', '15 min', 'Never'])}
        />
        <SettingLine
          glyph={g.monitorOff}
          title="Turn off monitors after"
          detail="With no input, locked or not"
          control={seg('offAfter', 'Turn off monitors after', ['5 min', '10 min', '30 min', 'Never'])}
        />
      </Group>
      <Group look={look(1)}>
        <SettingLine
          glyph={g.powerSleep}
          title="Lock before sleep"
          control={
            <Toggle checked={p.lockSleep} onChange={(v) => act.pref('lockSleep', v)} label="Lock before sleep" />
          }
        />
        <SettingLine
          glyph={g.coffee}
          title="Apps can keep the screen awake"
          detail="A video or a game playing holds off both timers"
          control={
            <Toggle
              checked={p.inhibit}
              onChange={(v) => act.pref('inhibit', v)}
              label="Apps can keep the screen awake"
            />
          }
        />
      </Group>
      <div style={look(2)}>
        <Button
          variant="secondary"
          size="sm"
          glyph={g.lock}
          onPress={() => act.toast('The lock screen shows for 5 s, nothing locks', g.lock)}
        >
          Preview the lock screen
        </Button>
      </div>
    </div>
  );
}
