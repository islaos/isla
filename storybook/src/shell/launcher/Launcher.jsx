// The launcher inside the island (shell/launcher/LauncherView.qml): the search field with its mode chips, and under it the body of the current mode, revealed once the island has grown.
import { useId } from 'react';
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { TextField } from '../../kit/fields/TextField.jsx';
import { useSpringOf } from '../../clock/history.js';
import { changesOf } from '../../pill/motion/deck.js';
import { Section } from '../hub/parts/Section.jsx';
import { AppsBody, CalcBody, ClipBody, EmojiBody } from './LauncherBodies.jsx';
import { bodyHeight, launcherSpec, modes, placeholder, resultsOf, stepOf } from './launcher-model.js';

const s = launcherSpec;

// ModeChip.qml: 32 px circles at the field's end; the active mode lit.
// Pressing one swaps the prefix and keeps what was typed after it.
function ModeChips({ mode, onMode }) {
  return modes.map((m) => (
    <CircleButton
      key={m.id}
      glyph={m.glyph}
      label={`${m.title} (type ${m.prefix})`}
      size={s.field.chip}
      variant={mode.id === m.id ? 'toggled' : 'quiet'}
      aria-pressed={mode.id === m.id}
      onPress={() => onMode?.(m)}
    />
  ));
}

const bodies = { apps: AppsBody, calc: CalcBody, emoji: EmojiBody, clip: ClipBody };

// The field's keys: moving the selection, Enter, Escape (LauncherKeys).
function keysOf(results, st, act) {
  return (e) => {
    const step = stepOf(e, results.mode);
    const count = results.items.length;
    if (step && count) {
      e.preventDefault();
      act.select?.(Math.max(0, Math.min(count - 1, st.sel + step)));
    } else if (e.key === 'Enter') {
      e.preventDefault();
      act.run?.(results.items[st.sel] ?? results.value, st.sel, results.mode);
    } else if (e.key === 'Escape') {
      e.preventDefault();
      act.close?.();
    } else if (e.key === 'Delete' && results.mode.id === 'clip' && count) {
      e.preventDefault();
      act.forget?.(results.items[st.sel]);
    }
  };
}

// `history`, `time`, `state` ({query, sel, clips}) from useHistory;
// `width` the body's current width; `act` ({query(text), select(i),
// run(item, i, mode), close(), forget(clip), menu(event, item)}), absent
// in a still story; `autoFocus` puts the caret in the field.
export function Launcher({ history, time, state: st, width, act = {}, autoFocus = false }) {
  const idBase = useId().replace(/:/g, '');
  const results = resultsOf(st.query, st.clips, st.catalog);
  const glide = useSpringOf(history, (h) => h.sel, s.highlight);
  const open = changesOf(history, (h) => h.view === 'launcher');
  const Body = bodies[results.mode.id] ?? AppsBody;
  const expr = results.mode.prefix ? st.query.slice(1).trim() : st.query;
  const onMode = (m) => act.query?.(results.mode.id === m.id ? expr : `${m.prefix}${expr}`);
  return (
    <div style={{ position: 'absolute', top: 0, left: (width - s.width) / 2, width: s.width }}>
      <Section
        changes={open}
        time={time}
        delay={s.delays.field}
        x={s.field.x}
        y={s.field.y}
        width={s.width - 2 * s.field.x}
        height={s.field.height}
        origin="top"
        fromScale={0.97}
      >
        <TextField
          size="lg"
          glyph={glyphs.search}
          label="Search apps, settings, sums, emoji and the clipboard"
          placeholder={placeholder}
          value={st.query}
          onChange={act.query}
          onKeyDown={keysOf(results, st, act)}
          autoFocus={autoFocus}
          trailing={<ModeChips mode={results.mode} onMode={onMode} />}
          forced={act.query ? {} : { focus: true }}
        />
      </Section>
      <Section
        changes={open}
        time={time}
        delay={s.delays.body}
        x={s.rows.x}
        y={s.top}
        width={s.width - 2 * s.rows.x}
        height={bodyHeight(results)}
        origin="top"
        fromScale={0.98}
        label={results.mode.title ?? 'Results'}
      >
        <Body
          items={results.items}
          value={results.value}
          expr={expr}
          query={expr}
          sel={st.sel}
          glide={glide}
          idBase={idBase}
          onRun={(item, i) => act.run?.(item, i, results.mode)}
          onMenu={act.menu}
        />
      </Section>
    </div>
  );
}
