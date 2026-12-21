// The scripted histories the stories share: one scene per state, played from the clock's start or frozen at an instant.
import { menuSpot, scene, typing } from './session-state.js';

const wrong = typing('hunter2', 0.3, 0.1);
const right = typing('isla', 0.3, 0.12);

// The attempt a story sends at `at`: the field clears and the check starts.
const send = (at, ok) => ({ at, state: { text: '', attempt: { at, ok } } });

export const greeter = {
  idle: (patch) => scene({ mode: 'greeter', ...patch }),
  typing: (patch) => scene({ mode: 'greeter', ...patch }, typing('islaplum', 0.3, 0.1)),
  caps: (patch) => scene({ mode: 'greeter', caps: true, ...patch }, typing('Isla', 0.3, 0.1)),
  wrong: (patch) => scene({ mode: 'greeter', ...patch }, [...wrong, send(1.2, false)]),
  busy: (patch) => scene({ mode: 'greeter', ...patch }, [...right, send(0.9, true)]),
  success: (patch) => scene({ mode: 'greeter', ...patch }, [...right, send(0.9, true)]),
  menu: (patch) => scene({ mode: 'greeter', menu: menuSpot, ...patch }),
  countdown: (action, patch) => scene({ mode: 'greeter', power: { action, at: 0 }, ...patch }),
};

export const lock = {
  idle: (patch) => scene({ mode: 'lock', weather: true, hidden: 3, ...patch }),
  typing: (patch) => scene({ mode: 'lock', weather: true, hidden: 3, ...patch }, typing('islaplum', 0.3, 0.1)),
  caps: (patch) => scene({ mode: 'lock', weather: true, hidden: 3, caps: true, ...patch }, typing('Isla', 0.3, 0.1)),
  wrong: (patch) => scene({ mode: 'lock', weather: true, hidden: 3, ...patch }, [...wrong, send(1.2, false)]),
  busy: (patch) => scene({ mode: 'lock', weather: true, hidden: 3, ...patch }, [...right, send(0.9, true)]),
  countdown: (action, patch) => scene({ mode: 'lock', weather: true, hidden: 3, power: { action, at: 0 }, ...patch }),
};
