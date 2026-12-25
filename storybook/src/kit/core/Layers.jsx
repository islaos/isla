// The layers drawn inside a pressable: the hover and press fills (shell/ui/motion/HoverFill.qml) and the keyboard focus ring (shell/panel/hub/HubRing.qml), each at a story-time level.
const fill = (color, level, radius) => ({
  position: 'absolute',
  inset: 0,
  borderRadius: radius,
  background: color,
  opacity: level,
  pointerEvents: 'none',
});

// HoverFill.qml: `fillHover` faded in by opacity over the face (never a
// colour animation between a translucent fill and an opaque face), and
// `fillPress` on top while pressed.
export function StateFills({
  hover = 0,
  press = 0,
  radius,
  hoverColor = 'var(--isla-fillHover)',
  pressColor = 'var(--isla-fillPress)',
}) {
  return (
    <>
      {hover > 0.001 ? <span aria-hidden="true" style={fill(hoverColor, hover, radius)} /> : null}
      {press > 0.001 ? <span aria-hidden="true" style={fill(pressColor, press, radius)} /> : null}
    </>
  );
}

// HubRing.qml: 2 px accent, 3 px outside the control, its radius the
// control's plus 3, faded in 120 ms. One ring for every control (the
// shell's Toggle and Chip drew an ink ring instead; see the kit's DESIGN.md).
export function FocusRing({ level = 0, radius = 0, offset = 3, color = 'var(--isla-accent)' }) {
  if (level <= 0.001) return null;
  return (
    <span
      aria-hidden="true"
      data-probe="focus-ring"
      style={{
        position: 'absolute',
        inset: -offset,
        borderRadius: typeof radius === 'number' ? radius + offset : radius,
        border: `2px solid ${color}`,
        opacity: level,
        pointerEvents: 'none',
      }}
    />
  );
}

// The reset every kit button starts from: no UA chrome, inherits the font.
export const bare = {
  appearance: 'none',
  border: 0,
  margin: 0,
  padding: 0,
  background: 'transparent',
  font: 'inherit',
  color: 'inherit',
  outline: 'none',
  position: 'relative',
  cursor: 'pointer',
  WebkitTapHighlightColor: 'transparent',
};
