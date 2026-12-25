// The screen the installer stands on: the blurred wallpaper the lock also uses, a scrim over it, scaled to fit the canvas.
import { FitDesk } from '../../settings/parts/FitDesk.jsx';
import spec from '../installer.spec.json';

// Lock Backdrop.qml: the wallpaper blurred and darkened. The mock paints two
// soft accent clouds on the desk colour instead of a picture.
const wall = [
  'radial-gradient(60% 70% at 16% 18%, color-mix(in srgb, var(--isla-accent) 38%, transparent), transparent 72%)',
  'radial-gradient(55% 65% at 88% 84%, color-mix(in srgb, var(--isla-accent) 20%, var(--isla-danger) 14%), transparent 72%)',
  'var(--isla-desk)',
].join(', ');

export function Backdrop({ children }) {
  return (
    <div style={{ position: 'absolute', inset: 0, background: wall, overflow: 'hidden' }}>
      <div
        aria-hidden="true"
        style={{ position: 'absolute', inset: 0, background: 'color-mix(in srgb, var(--isla-sheet) 38%, transparent)' }}
      />
      {children}
    </div>
  );
}

export function Stage({ children }) {
  return (
    <FitDesk width={spec.stage.width} height={spec.stage.height}>
      <Backdrop>{children}</Backdrop>
    </FitDesk>
  );
}

// The installer window: a sheet centred on the stage.
export function Window({ label, children }) {
  const w = spec.window;
  return (
    <div
      role="dialog"
      aria-label={label}
      style={{
        position: 'absolute',
        left: (spec.stage.width - w.width) / 2,
        top: (spec.stage.height - w.height) / 2,
        width: w.width,
        height: w.height,
        borderRadius: w.radius,
        background: 'var(--isla-sheet)',
        boxShadow: '0 8px 28px var(--isla-shadow)',
      }}
    >
      {children}
    </div>
  );
}
