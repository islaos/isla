// Plays a feature's scripted steps on the desk: each step sets a frame and says how long it holds; it ends on the last frame with Replay, or steps by hand under reduced motion.
(function () {
  'use strict';

  const X = window.IslaExplorer;

  // A step is `(ctx) => holdMs`; a step without a number holds 1600 ms.
  const HOLD = 1600;

  // Runs `steps` 0..last at once, for reduced motion and stepping back: the
  // island snaps (its springs do under reduced motion), so the last call's
  // frame is what shows.
  function jump(ctx, steps, last) {
    for (let i = 0; i <= last; i++) steps[i](ctx);
  }

  X.runner = {
    // `detail.tour` hands the end to the tour instead of offering Replay;
    // `detail.step` opens the manual view at that frame.
    run(ctx, steps, detail) {
      const tour = detail && detail.tour;
      if (detail && detail.step !== undefined) return this.manual(ctx, steps, detail.step);
      if (ctx.reduced() && !tour) return this.manual(ctx, steps);
      let i = 0;
      const next = () => {
        if (i >= steps.length) {
          if (tour) tour.done();
          else X.caption.controls([{ label: 'Replay', run: () => X.play(ctx.feature.id) }]);
          return;
        }
        const hold = steps[i++](ctx);
        ctx.later(next, typeof hold === 'number' ? hold : HOLD);
      };
      X.caption.controls([]);
      next();
      return { stop() {} };
    },

    // Reduced motion: the last frame at once, Back and Next to step through.
    manual(ctx, steps, at) {
      const last = at === undefined ? steps.length - 1 : at;
      const go = (to) => X.play(ctx.feature.id, { step: to });
      jump(ctx, steps, last);
      X.caption.controls([
        { label: 'Back', run: () => go(Math.max(0, last - 1)), disabled: last === 0, keep: true },
        { label: `Step ${last + 1} of ${steps.length}`, info: true },
        { label: 'Next', run: () => go(Math.min(steps.length - 1, last + 1)), disabled: last === steps.length - 1, keep: true },
      ]);
      return { stop() {} };
    },
  };
})();

