// Wallpaper and theme: the source, the monitors it goes to, a searchable grid of the folder, the step buttons, playback for moving wallpapers, and the light and dark scheme.
import { Button } from '../../../kit/buttons/Button.jsx';
import { SegmentedControl } from '../../../kit/controls/SegmentedControl.jsx';
import { FocusRing, bare } from '../../../kit/core/Layers.jsx';
import { usePressable } from '../../../kit/core/use-press.js';
import { TextField } from '../../../kit/fields/TextField.jsx';
import { Glyph } from '../../../pill/content/bits.jsx';
import { Group, GroupNote, SettingLine } from '../../parts/Group.jsx';
import { Chip } from '../../parts/Marks.jsx';
import { g } from '../../parts/glyphs-extra.js';
import { wallpapers } from '../../data/fixtures.js';

// A wallpaper tile painted from two tokens (the stories carry no images).
// Picked: a 2 px accent ring 3 px out and a check disc (proposed; today
// the pick is a 2 px border that the image's own colours can hide).
function Thumb({ wp, picked, onPress }) {
  const { handlers, look } = usePressable({}, 'tile');
  return (
    <button
      type="button"
      aria-label={wp.name}
      aria-pressed={picked}
      onClick={onPress}
      {...handlers}
      style={{
        ...bare,
        aspectRatio: '16 / 10',
        borderRadius: 12,
        cursor: 'pointer',
        transform: `scale(${look.scale})`,
        boxShadow: picked ? '0 0 0 2px var(--isla-sheet), 0 0 0 4px var(--isla-accent)' : undefined,
      }}
    >
      <span
        aria-hidden="true"
        style={{
          position: 'absolute',
          inset: 0,
          borderRadius: 12,
          background: `linear-gradient(135deg, var(--isla-${wp.a}), var(--isla-${wp.b}))`,
        }}
      />
      <span
        aria-hidden="true"
        style={{
          position: 'absolute',
          inset: 0,
          borderRadius: 12,
          background: 'var(--isla-ink)',
          opacity: look.hover * 0.08,
        }}
      />
      {picked ? (
        <span
          aria-hidden="true"
          style={{
            position: 'absolute',
            right: 6,
            top: 6,
            width: 20,
            height: 20,
            borderRadius: 10,
            background: 'var(--isla-accent)',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
          }}
        >
          <Glyph code={g.check} size={14} color="var(--isla-inkOnAccent)" />
        </span>
      ) : null}
      <FocusRing level={look.focus} radius={12} />
    </button>
  );
}

function Picker({ st, act, width }) {
  const p = st.prefs;
  const shown = wallpapers.filter((w) => w.name.toLowerCase().includes(p.wpQuery.toLowerCase()));
  const cols = width > 500 ? 4 : 3;
  const step = (d) =>
    act.pref(
      'wallpaper',
      wallpapers[(wallpapers.findIndex((w) => w.id === p.wallpaper) + d + wallpapers.length) % wallpapers.length].id,
    );
  return (
    <div style={{ display: 'grid', gap: 12, padding: '4px 8px 8px' }}>
      <SegmentedControl
        label="Source"
        value={p.wpSource}
        onChange={(v) => act.pref('wpSource', v)}
        options={[
          { value: 'images', label: 'Images', glyph: g.image },
          { value: 'shaders', label: 'Shaders', glyph: g.palette },
          { value: 'videos', label: 'Videos', glyph: g.video },
          { value: 'workshop', label: 'Workshop', glyph: g.steam },
        ]}
      />
      <div style={{ display: 'flex', alignItems: 'center', gap: 6, flexWrap: 'wrap' }}>
        <span style={{ fontSize: 12, color: 'var(--isla-inkDim)', marginRight: 'auto' }}>
          ~/Pictures/wallpapers, 8 images
        </span>
        {[
          ['both', 'Both monitors'],
          ['left', 'Left'],
          ['right', 'Right'],
        ].map(([id, label]) => (
          <Chip
            key={id}
            label={label}
            glyph={g.monitor}
            on={p.wpTarget === id}
            onPress={() => act.pref('wpTarget', id)}
          />
        ))}
      </div>
      <TextField
        value={p.wpQuery}
        onChange={(v) => act.pref('wpQuery', v)}
        placeholder="Search wallpapers"
        label="Search wallpapers"
        glyph={g.search}
        clearable
      />
      {shown.length ? (
        <div style={{ display: 'grid', gridTemplateColumns: `repeat(${cols}, 1fr)`, gap: 10 }}>
          {shown.map((w) => (
            <Thumb key={w.id} wp={w} picked={w.id === p.wallpaper} onPress={() => act.pref('wallpaper', w.id)} />
          ))}
        </div>
      ) : (
        <GroupNote glyph={g.imageSearch}>{`No wallpaper is named like "${p.wpQuery}".`}</GroupNote>
      )}
      <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
        <Button size="sm" glyph={g.previous} onPress={() => step(-1)}>
          Previous
        </Button>
        <Button size="sm" glyph={g.next} onPress={() => step(1)}>
          Next
        </Button>
        <Button size="sm" glyph={g.shuffle} onPress={() => step(3)}>
          Random
        </Button>
        <Button
          size="sm"
          variant="quiet"
          glyph={g.web}
          style={{ marginLeft: 'auto' }}
          onPress={() => act.toast('Wallhaven opens in the browser', g.web)}
        >
          Browse Wallhaven
        </Button>
      </div>
    </div>
  );
}

export function WallpaperPage({ st, act, look, width = 616 }) {
  const p = st.prefs;
  const moving = p.wpSource === 'shaders' || p.wpSource === 'videos';
  return (
    <div style={{ display: 'grid', gap: 12 }}>
      <Group label="Wallpaper" look={look(0)}>
        <Picker st={st} act={act} width={width} />
      </Group>
      {moving ? (
        <Group label="Playback" look={look(1)}>
          <SettingLine
            title="Frame rate"
            control={
              <SegmentedControl
                label="Frame rate"
                value={p.wpFps ?? '30'}
                onChange={(v) => act.pref('wpFps', v)}
                options={['24', '30', '60', 'Display'].map((v) => ({ value: v, label: v }))}
              />
            }
          />
          <SettingLine
            title="Speed"
            control={
              <SegmentedControl
                label="Speed"
                value={p.wpSpeed ?? '1x'}
                onChange={(v) => act.pref('wpSpeed', v)}
                options={['1x', '2x', '4x', '8x'].map((v) => ({ value: v, label: v }))}
              />
            }
          />
        </Group>
      ) : null}
      <Group label="Theme" look={look(moving ? 2 : 1)}>
        <SettingLine
          glyph={g.themeLightDark}
          title="Appearance"
          detail="Automatic follows the time of day"
          control={
            <SegmentedControl
              label="Appearance"
              value={p.scheme}
              onChange={(v) => act.pref('scheme', v)}
              options={[
                { value: 'auto', label: 'Automatic' },
                { value: 'light', label: 'Light' },
                { value: 'dark', label: 'Dark' },
              ]}
            />
          }
        />
      </Group>
    </div>
  );
}
