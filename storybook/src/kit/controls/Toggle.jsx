// The settings switch (shell/settings/Toggle.qml): 36 x 22, the accent faded in over the fill track and the knob sliding right when on.
import { FocusRing, bare } from '../core/Layers.jsx';
import { usePress } from '../core/use-press.js';
import { curves, prefersReducedMotion, useTween } from '../core/use-track.js';

// Toggle.qml: 36 x 22, radius 11, 1 px border (`border`, the accent when
// on); knob 16 at x 3 or 17, `knob` off and `inkOnAccent` on; both 200 ms
// OutCubic. Proposed: the knob stretches to 20 wide while pressed, so the
// press reads before the flip.
export const toggleSpec = { width: 36, height: 22, knob: 16, inset: 3, ms: 200, pressStretch: 4 };

// `checked`, `onChange(next)`, `label` (accessible name), `disabled`,
// `forced` states.
export function Toggle({ checked, onChange, label, disabled = false, forced, style }) {
  const { handlers, pressed, focused } = usePress({ disabled, forced });
  const ms = prefersReducedMotion() ? 0 : toggleSpec.ms;
  const on = useTween(checked, ms, curves.outCubic);
  const stretch = useTween(pressed, 120) * toggleSpec.pressStretch;
  const focus = useTween(focused, 120);
  const s = toggleSpec;
  const travel = s.width - 2 * s.inset - s.knob;
  const knobW = s.knob + stretch;
  const x = s.inset + on * (travel - stretch);
  return (
    <button
      type="button"
      role="switch"
      aria-checked={checked}
      aria-label={label}
      disabled={disabled}
      onClick={() => onChange?.(!checked)}
      {...handlers}
      style={{
        ...bare,
        width: s.width,
        height: s.height,
        flex: 'none',
        borderRadius: s.height / 2,
        background: 'var(--isla-well)',
        boxShadow: `inset 0 0 0 1px ${checked ? 'var(--isla-accent)' : 'var(--isla-border)'}`,
        opacity: disabled ? 0.34 : 1,
        cursor: disabled ? 'default' : 'pointer',
        ...style,
      }}
    >
      <span
        aria-hidden="true"
        style={{
          position: 'absolute',
          inset: 0,
          borderRadius: s.height / 2,
          background: 'var(--isla-accent)',
          opacity: on,
        }}
      />
      <span
        aria-hidden="true"
        style={{
          position: 'absolute',
          top: s.inset,
          left: x,
          width: knobW,
          height: s.knob,
          borderRadius: s.knob / 2,
          background: `color-mix(in srgb, var(--isla-knob), var(--isla-inkOnAccent) ${(on * 100).toFixed(1)}%)`,
          boxShadow: '0 1px 2px var(--isla-shadow)',
        }}
      />
      <FocusRing level={focus} radius={s.height / 2} />
    </button>
  );
}
