// The power choices both screens and the installer offer: the items of the menu, and the countdown card that follows Restart and Shut down (shell/lock/countdown/LockCountdown.qml).
import { Button } from '../../kit/buttons/Button.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { Glyph } from '../../pill/content/bits.jsx';
import spec from '../session.spec.json';

// What each action says it does (shell/services/power/power.js).
export const powerCopy = {
  sleep: { name: 'Sleep', glyph: 0xf04b2, note: 'The screen turns off. Press any key to wake it.' },
  reboot: { name: 'Restart', glyph: 0xf0709, note: 'Your apps close and the computer starts again.' },
  poweroff: { name: 'Shut down', glyph: glyphs.power, note: 'Your apps close and the computer turns off.' },
};

// Menu items for ContextMenu; `pick(action)` runs on a choice.
export const powerItems = (pick) =>
  ['sleep', 'reboot', 'poweroff'].map((id) => ({
    text: powerCopy[id].name,
    glyph: powerCopy[id].glyph,
    danger: id === 'poweroff',
    action: () => pick(id),
  }));

// The 10 s ring, "{Action} in {n} s", what happens, Cancel (quiet) and
// "{Action} now" (danger). At 0 the action has run.
export function Countdown({ action, left, onCancel, onNow }) {
  const c = powerCopy[action];
  const r = spec.countdown.ring / 2 - 3;
  const len = 2 * Math.PI * r;
  const gone = left <= 0;
  return (
    <div style={{ display: 'grid', gap: 12 }}>
      <div style={{ display: 'flex', alignItems: 'center', gap: 14 }}>
        <svg
          width={spec.countdown.ring}
          height={spec.countdown.ring}
          style={{ flex: 'none', transform: 'rotate(-90deg)' }}
          aria-hidden="true"
        >
          <circle
            cx={spec.countdown.ring / 2}
            cy={spec.countdown.ring / 2}
            r={r}
            fill="none"
            stroke="var(--isla-fill)"
            strokeWidth={4}
          />
          <circle
            cx={spec.countdown.ring / 2}
            cy={spec.countdown.ring / 2}
            r={r}
            fill="none"
            stroke="var(--isla-danger)"
            strokeWidth={4}
            strokeLinecap="round"
            strokeDasharray={`${(left / spec.countdown.seconds) * len} ${len}`}
          />
        </svg>
        <div style={{ display: 'grid', gap: 2, minWidth: 0 }}>
          <span style={{ fontSize: 15, fontWeight: 700 }}>{gone ? `${c.name} now` : `${c.name} in ${left} s`}</span>
          <span style={{ fontSize: 13, color: 'var(--isla-inkDim)' }}>{c.note}</span>
        </div>
      </div>
      <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 8 }}>
        <Button variant="quiet" onPress={onCancel} disabled={gone} style={{ width: '100%' }}>
          Cancel
        </Button>
        <Button variant="destructive" glyph={c.glyph} onPress={onNow} disabled={gone} style={{ width: '100%' }}>
          {c.name} now
        </Button>
      </div>
    </div>
  );
}
