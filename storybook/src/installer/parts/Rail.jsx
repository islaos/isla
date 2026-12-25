// The stepper rail: the steps in four groups, a selection that slides on a spring, done steps you can go back to, the rest locked.
import {
  CircleButton,
  FocusRing,
  StateFills,
  bare,
  glyphs,
  mergeHandlers,
  motion,
  usePressable,
  useSpring,
} from '../../kit';
import { Glyph } from '../../pill/content/bits.jsx';
import spec from '../installer.spec.json';
import { groups, indexOf, steps } from '../data/steps.js';

const r = spec.rail;

function yOf(id) {
  let y = 0;
  for (const group of groups) {
    y += r.group;
    for (const s of steps.filter((x) => x.group === group)) {
      if (s.id === id) return y;
      y += r.item + r.gap;
    }
  }
  return y;
}

function Disc({ state, glyph }) {
  const done = state === 'done';
  return (
    <span
      aria-hidden="true"
      style={{
        position: 'absolute',
        left: r.glyphX,
        width: r.disc,
        height: r.disc,
        borderRadius: '50%',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        background: done ? 'var(--isla-accent)' : 'var(--isla-fill)',
        boxShadow: state === 'now' ? 'inset 0 0 0 2px var(--isla-accent)' : undefined,
      }}
    >
      <Glyph
        code={done ? glyphs.check : glyph}
        size={12}
        color={done ? 'var(--isla-inkOnAccent)' : state === 'now' ? 'var(--isla-accent)' : 'var(--isla-inkFaint)'}
      />
    </span>
  );
}

function Item({ s, state, onPick }) {
  const open = state === 'done';
  const { handlers, look } = usePressable({ disabled: !open }, 'row');
  return (
    <button
      type="button"
      disabled={!open}
      aria-current={state === 'now' ? 'step' : undefined}
      onClick={() => onPick(s.id)}
      {...mergeHandlers(handlers)}
      style={{
        ...bare,
        width: '100%',
        height: r.item,
        marginBottom: r.gap,
        borderRadius: 10,
        display: 'flex',
        alignItems: 'center',
        cursor: open ? 'pointer' : 'default',
        transform: `scale(${look.scale})`,
      }}
    >
      <StateFills hover={look.hover} press={look.press} radius={10} />
      <Disc state={state} glyph={s.glyph} />
      <span
        style={{
          position: 'absolute',
          left: r.labelX,
          top: 0,
          bottom: 0,
          display: 'flex',
          alignItems: 'center',
          fontSize: 13,
          fontWeight: state === 'now' ? 700 : 400,
          color: state === 'todo' ? 'var(--isla-inkDim)' : 'var(--isla-ink)',
          whiteSpace: 'nowrap',
        }}
      >
        {s.title}
      </span>
      <FocusRing level={look.focus} radius={10} offset={-1} />
    </button>
  );
}

// `step` is the current id (done counts as past the last), `locked` freezes going back (while installing).
export function Rail({ step, locked, onPick, onExit }) {
  const at = indexOf(step);
  const y = useSpring(yOf(step), motion.slide);
  return (
    <nav
      aria-label="Installation steps"
      style={{
        position: 'absolute',
        left: r.x,
        top: r.y,
        bottom: r.y,
        width: r.width,
        borderRadius: r.radius,
        background: 'var(--isla-raised)',
        padding: r.pad,
        boxSizing: 'border-box',
      }}
    >
      <div style={{ height: r.title - r.pad, display: 'flex', alignItems: 'center', gap: 8 }}>
        <CircleButton
          glyph={glyphs.close}
          label="Close the installer"
          size={32}
          variant="quiet"
          disabled={locked}
          onPress={onExit}
        />
        <h1 style={{ margin: 0, fontSize: 15, fontWeight: 700 }}>Install islaOS</h1>
      </div>
      <div style={{ position: 'relative' }}>
        <span
          aria-hidden="true"
          style={{
            position: 'absolute',
            left: 0,
            right: 0,
            top: y,
            height: r.item,
            opacity: step === 'done' ? 0 : 1,
            borderRadius: 10,
            background: 'var(--isla-selected)',
          }}
        />
        {groups.map((group) => (
          <section key={group} aria-label={group}>
            <h2
              style={{
                margin: 0,
                height: r.group,
                display: 'flex',
                alignItems: 'flex-end',
                boxSizing: 'border-box',
                paddingBottom: 4,
                paddingLeft: 6,
                fontSize: 11,
                fontWeight: 700,
                color: 'var(--isla-inkFaint)',
              }}
            >
              {group}
            </h2>
            {steps
              .filter((s) => s.group === group)
              .map((s) => (
                <Item
                  key={s.id}
                  s={s}
                  state={indexOf(s.id) < at ? 'done' : s.id === step ? 'now' : 'todo'}
                  onPick={locked ? () => {} : onPick}
                />
              ))}
          </section>
        ))}
      </div>
      <p
        style={{
          position: 'absolute',
          left: 16,
          right: 16,
          bottom: 14,
          margin: 0,
          fontSize: 12,
          lineHeight: '16px',
          color: 'var(--isla-inkDim)',
          textWrap: 'pretty',
        }}
      >
        {step === 'done'
          ? 'islaOS is installed on this disk.'
          : locked
            ? 'Installing. Keep the computer on and plugged in.'
            : 'Nothing is written to your disk until you press Install.'}
      </p>
    </nav>
  );
}
