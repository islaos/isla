// The session stories' state over time: what is on the card, the password attempt its outcome derives from, and the script helpers the stories share.
import { people, password } from './fixtures.js';
import spec from '../session.spec.json';

export const { timing } = spec;

// `mode`: 'greeter' or 'lock'. `users` how many accounts the machine has
// (greeter only; more than one adds the picker), `user` the one shown,
// `picker` the account list open instead of the form. `text` is the
// password typed, `caps` Caps Lock, `focused` the field's ring. `attempt`
// is {at, ok}: the check started at `at`; busy for authS, then failed or
// leaving. `menu` the greeter's power menu ({x, y} on the desk), `power`
// {action, at} the countdown, `media`, `weather` and `hidden` the lock's
// extras, `toast` {text, at}, `layout` the keyboard layout code.
export const sessionBase = {
  mode: 'greeter',
  users: 1,
  user: people[0].id,
  picker: false,
  text: '',
  caps: false,
  focused: true,
  attempt: null,
  menu: false,
  power: null,
  media: false,
  weather: false,
  hidden: 0,
  toast: null,
  layout: 'US',
  focusUser: null,
  focusWho: false,
  focusFooter: null,
};

// One state at time 0.
export const scriptOf = (patch = {}) => [{ at: 0, state: { ...sessionBase, ...patch } }];

// The password typed one key at a time from `from`, `step` apart.
export function typing(text, from = 0.3, step = 0.12) {
  return [...text].map((_, i) => ({ at: from + i * step, state: { text: text.slice(0, i + 1) } }));
}

// A script: the base `patch`, then the timed `steps`.
export const scene = (patch, steps = []) => [...scriptOf(patch), ...steps];

const clamp = (v) => Math.min(1, Math.max(0, v));

// What the attempt is doing at `time`: `busy` (PAM is checking), `failed`
// (the check said no and the line shows it), `shake` (0..1 through the
// shake, null when still) and `leave` (0..1 through the card going away
// after a yes).
export function phaseOf(state, time) {
  const a = state.attempt;
  const none = { busy: false, failed: false, shake: null, leave: 0 };
  if (!a || time < a.at) return none;
  const end = a.at + timing.authS;
  if (time < end) return { ...none, busy: true };
  const since = time - end;
  if (a.ok) return { ...none, busy: true, leave: clamp(since / (spec.card.outMs / 1000)) };
  const k = since / (spec.field.shakeMs / 1000);
  return { ...none, failed: true, shake: k < 1 ? k : null };
}

// The attempt a typed password makes at `at`.
export const attemptOf = (text, at) => ({ at, ok: text === password });

// The seconds left on a power countdown at `time`.
export const secondsLeft = (power, time) => Math.max(0, Math.ceil(spec.countdown.seconds - (time - power.at)));

// The shake's horizontal offset at progress `k`, linear between the keyframes.
export function shakeAt(k) {
  if (k === null) return 0;
  const f = spec.field.shakePx;
  const x = k * (f.length - 1);
  const i = Math.min(f.length - 2, Math.floor(x));
  return f[i] + (f[i + 1] - f[i]) * (x - i);
}

export const personOf = (id) => people.find((p) => p.id === id) ?? people[0];

// Which pane the card's slot holds, and how tall it is.
export const slotOf = (s) => (s.power ? 'power' : s.picker ? 'picker' : 'form');
export const slotHeight = (s) =>
  ({ form: 76, picker: s.users * spec.picker.row + (s.users - 1) * spec.picker.gap, power: 116 })[slotOf(s)];

// Seconds since the slot last changed pane, for the crossfade.
export function sinceSlot(history, time) {
  let at = 0;
  let last = slotOf(history[0].state);
  for (const entry of history) {
    if (entry.at > time) break;
    if (slotOf(entry.state) !== last) at = entry.at;
    last = slotOf(entry.state);
  }
  return time - at;
}

// Where the greeter's power menu opens on the desk in a still.
export const menuSpot = { x: 690, y: 524 };
