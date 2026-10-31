// The island's own settings on the desk: the interface size (Super+Alt+= and -, Super+Alt+0 resets) and Demo mode (Super+Alt+P), which hides messages and names.
(function () {
  'use strict';

  const X = window.IslaExplorer;
  const STEPS = [0.8, 0.9, 1, 1.1, 1.25];

  function setScale(k) {
    X.uiScale = k;
    if (!X.current) X.island.setScale(k);
    X.say(`Interface size ${Math.round(k * 100)}%: the whole island, every state. **Super+Alt+0** resets it.`);
  }

  X.size = {
    step(dir) {
      const i = STEPS.indexOf(X.uiScale);
      setScale(STEPS[Math.max(0, Math.min(STEPS.length - 1, i + dir))]);
    },
    reset: () => setScale(1),
    // The caption's buttons stand in for the keys.
    show() {
      X.rest();
      X.caption.show(window.IslaFeatures.byId('size'));
      X.caption.controls([
        { label: 'Smaller', run: () => X.size.step(-1), keep: true },
        { label: 'Bigger', run: () => X.size.step(1), keep: true },
        { label: 'Reset', run: () => X.size.reset(), keep: true },
      ]);
      X.say('**Super+Alt+=** and **-** make the whole island bigger or smaller; the buttons here do the same.');
    },
  };

  X.demoMode = {
    toggle() {
      X.set('demo', !X.state.demo);
      X.say(X.state.demo ? 'Demo mode: messages and names are hidden, for recordings. **Super+Alt+P** shows them again.' : 'Demo mode is off: names and messages show again.');
      X.caption.controls([{ label: X.state.demo ? 'Show names again' : 'Hide names', run: () => X.demoMode.toggle(), keep: true }]);
    },
  };
})();
