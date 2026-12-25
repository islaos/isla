// The closed island's content: the workspace number or the full workspace strip, the media slots, the clock, the status glyphs and the in-use dots, all tweened in story time.
import { glyphs } from '../../kit/core/glyphs.js';
import { useSpringOf } from '../../clock/history.js';
import { Artwork, Glyph, Waveform } from '../../pill/content/bits.jsx';
import { changesOf, mediaSlotAt } from '../../pill/motion/deck.js';
import { fixedTweenAt } from '../../pill/motion/tween.js';
import { inUseTints, restSpec as s, statusOf, stripWidth } from './rest-model.js';

const statusGlyph = {
  micMuted: [glyphs.microphoneOff, 'var(--isla-danger)', 'Microphone muted'],
  awake: [glyphs.coffee, 'var(--isla-inkDim)', 'Keeping awake'],
  dnd: [glyphs.bellOff, 'var(--isla-inkDim)', 'Do not disturb'],
  game: [glyphs.gamepad, 'var(--isla-inkDim)', 'Game mode'],
};

// RestForm.qml:48-57: the workspace number on a 16 px fillHover disc.
function WorkspaceChip({ active }) {
  return (
    <span
      aria-label={`Workspace ${active}`}
      style={{
        width: s.chip.size,
        height: s.chip.size,
        borderRadius: s.chip.radius,
        background: 'var(--isla-fillHover)',
        display: 'inline-flex',
        alignItems: 'center',
        justifyContent: 'center',
        fontSize: s.chip.font,
        fontWeight: 700,
        color: 'var(--isla-inkDim)',
        fontVariantNumeric: 'tabular-nums',
      }}
    >
      {active}
    </span>
  );
}

// WorkspaceStrip.qml:20-123: 20 px cells 1 apart, the accent lens on a
// 0.36 / 0.72 spring; a digit under the lens turns inkOnAccent as it
// passes; urgent cells on attentionTint; empty ones in inkFaint (proposed).
function WorkspaceStrip({ workspaces, history, onPick }) {
  const pitch = s.strip.cell + s.strip.gap;
  const lens = useSpringOf(history, (st) => st.workspaces.findIndex((w) => w.id === st.active), s.strip.lens);
  return (
    <div
      role="radiogroup"
      aria-label="Workspaces"
      style={{ position: 'relative', width: stripWidth(workspaces.length), height: s.strip.cell, flex: 'none' }}
    >
      <span
        aria-hidden="true"
        style={{
          position: 'absolute',
          top: 0,
          left: 0,
          width: s.strip.cell,
          height: s.strip.cell,
          borderRadius: s.strip.cell / 2,
          background: 'var(--isla-accent)',
          transform: `translateX(${lens * pitch}px)`,
        }}
      />
      {workspaces.map((w, i) => {
        const under = Math.max(0, 1 - Math.abs(lens - i));
        const base = w.urgent ? 'var(--isla-attention)' : w.occupied ? 'var(--isla-inkDim)' : 'var(--isla-inkFaint)';
        return (
          <button
            key={w.id}
            type="button"
            role="radio"
            aria-checked={under > 0.5}
            aria-label={`Workspace ${w.id}${w.urgent ? ', needs attention' : ''}${w.occupied ? '' : ', empty'}`}
            onClick={() => onPick?.(w.id)}
            tabIndex={onPick ? 0 : -1}
            style={{
              all: 'unset',
              position: 'absolute',
              top: 0,
              left: i * pitch,
              width: s.strip.cell,
              height: s.strip.cell,
              borderRadius: s.strip.cell / 2,
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
              cursor: onPick ? 'pointer' : 'default',
              background: w.urgent && under < 0.5 ? 'var(--isla-attentionTint)' : 'transparent',
              fontSize: s.strip.font,
              fontWeight: 700,
              fontVariantNumeric: 'tabular-nums',
              color: `color-mix(in srgb, ${base}, var(--isla-inkOnAccent) ${(under * 100).toFixed(1)}%)`,
            }}
          >
            {w.id}
          </button>
        );
      })}
    </div>
  );
}

function Slot({ width, opacity, align, children }) {
  return (
    <div
      style={{
        width,
        height: s.height,
        opacity,
        overflow: 'hidden',
        display: 'flex',
        alignItems: 'center',
        justifyContent: align,
        flex: 'none',
      }}
    >
      {children}
    </div>
  );
}

// InUseDots.qml: 6 px dots 4 apart after a 4 px lead, one per device in use.
function InUse({ inUse }) {
  if (!inUse?.length) return null;
  return (
    <span
      role="img"
      aria-label={`In use: ${inUse.join(', ')}`}
      style={{ display: 'flex', gap: s.dots.gap, marginLeft: s.dots.lead, flex: 'none' }}
    >
      {inUse.map((k) => (
        <span
          key={k}
          style={{ width: s.dots.dot, height: s.dots.dot, borderRadius: '50%', background: inUseTints[k] }}
        />
      ))}
    </span>
  );
}

// `history` and `time` from useHistory; the state is {form, workspaces,
// active, media, inUse, micMuted, awake, dnd, game}; `onPick(id)` makes
// the strip's cells buttons.
export function RestRow({ history, time, state, clock, onPick }) {
  const slot = mediaSlotAt(history, time);
  const full = fixedTweenAt(
    changesOf(history, (st) => (st.form === 'full' ? 1 : 0)),
    time,
    220,
  );
  const status = statusOf(state);
  const leadW = fixedTweenAt(
    changesOf(history, (st) => (st.form === 'full' ? stripWidth(st.workspaces.length) : s.chip.size)),
    time,
    s.widthMs,
  );
  return (
    <div
      style={{
        position: 'absolute',
        inset: 0,
        display: 'flex',
        alignItems: 'center',
        paddingLeft: s.padLeftChip,
        whiteSpace: 'nowrap',
      }}
    >
      <span
        style={{
          position: 'relative',
          width: leadW,
          height: s.strip.cell,
          marginRight: s.gap,
          flex: 'none',
          display: 'flex',
          alignItems: 'center',
        }}
      >
        <span
          style={{ position: 'absolute', left: 0, top: 2, opacity: 1 - full, display: full > 0.99 ? 'none' : 'flex' }}
        >
          <WorkspaceChip active={state.active} />
        </span>
        <span style={{ position: 'absolute', left: 0, top: 0, opacity: full, display: full < 0.01 ? 'none' : 'block' }}>
          <WorkspaceStrip workspaces={state.workspaces} history={history} onPick={onPick} />
        </span>
      </span>
      <Slot width={slot.width} opacity={slot.opacity} align="flex-start">
        <Artwork size={s.art} radius={5} />
      </Slot>
      <span style={{ fontSize: 14, fontWeight: 700, fontVariantNumeric: 'tabular-nums', flex: 'none' }}>{clock}</span>
      <Slot width={slot.width} opacity={slot.opacity} align="flex-end">
        <Waveform time={time} />
      </Slot>
      {status.length ? (
        <span style={{ display: 'flex', gap: s.status.spacing, marginLeft: s.gap, flex: 'none' }}>
          {status.map((k) => (
            <span key={k} role="img" aria-label={statusGlyph[k][2]}>
              <Glyph code={statusGlyph[k][0]} size={s.status.glyph} color={statusGlyph[k][1]} />
            </span>
          ))}
        </span>
      ) : null}
      <InUse inUse={state.inUse} />
    </div>
  );
}
