// What a viewer can do on the session stories, as history sends: type, submit, Esc, pick an account, open the power menu, start and cancel a countdown, start over. A still gets `inert`.
import { clock } from '../../clock/clock.js';
import { layouts } from './fixtures.js';
import { attemptOf, phaseOf } from './session-state.js';
import { powerCopy } from '../parts/PowerMenu.jsx';

const none = () => {};

export const inert = {
  type: none,
  submit: none,
  escape: none,
  caps: none,
  pick: none,
  togglePicker: none,
  openMenu: none,
  closeMenu: none,
  power: none,
  cancelPower: none,
  layout: none,
  toast: none,
  reset: none,
};

// `state` is the history's latest, `send` its writer, `stage` the desk's
// ref (the menu's coordinates are desk pixels).
export function sessionAct(state, send, stage, pointIn) {
  const now = () => clock.get().time;
  const busy = () => phaseOf(state, now()).busy;
  const clearAttempt = { attempt: null };
  return {
    type: (text) => !busy() && send({ text, ...clearAttempt }),
    submit: () => {
      if (busy() || !state.text) return;
      send({ text: '', attempt: attemptOf(state.text, now()) });
    },
    escape: () => {
      if (state.menu) return send({ menu: false });
      if (state.power) return send({ power: null });
      if (state.picker) return send({ picker: false });
      send({ text: '', ...clearAttempt });
    },
    caps: (caps) => caps !== state.caps && send({ caps }),
    pick: (user) => send({ user, picker: false, text: '', ...clearAttempt }),
    togglePicker: () => send({ picker: !state.picker, text: '', ...clearAttempt }),
    openMenu: (event) => stage.current && send({ menu: pointIn(stage.current, event) }),
    closeMenu: () => send({ menu: false }),
    power: (action) =>
      action === 'sleep'
        ? send({
            menu: false,
            toast: { text: `${powerCopy.sleep.name}: the screen turns off, any key wakes it.`, at: now() },
          })
        : send({ menu: false, power: { action, at: now() } }),
    cancelPower: () => send({ power: null }),
    layout: () => send({ layout: layouts[(layouts.indexOf(state.layout) + 1) % layouts.length] }),
    toast: () => send({ toast: { text: 'Media keys work here too.', at: now() } }),
    reset: () => send({ text: '', attempt: null, picker: false, power: null, menu: false }),
  };
}
