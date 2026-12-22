// The page's device budget: starts framebudget's core, which keeps the boot script's decision current.
//
// What a device can afford is decided by framebudget (https://framebudget.dev), per effect. The page
// works the same with any set of effects. The effects it uses, from the library's default registry:
//
//   entrances  the page's motion: the island's springs, the tagline's word reveal, the demos' and the
//              explorer's played steps, smooth scrolling, every CSS transition and animation. Without
//              it the page moves as under reduced motion (Isla.reduced(), island/motion.js) and holds
//              still (site/base.css).
//   shimmer    the loops that run on their own: the wallpaper stage's drifting color fields (paused,
//              demos/wallpaper.js), the explorer desk's shader (css/explorer/budget.css), the music
//              wave (island/motion.css), the meeting, call and recording pulses and the speaking ring
//              (island/calendar/, island/slack/). Without it each holds its reduced-motion frame.
//   blur       the island's content revealing out of a blur (gated in island/motion.css), the glance
//              pager's blur while paging (deck/pager.js), and the explorer's frosted scrim
//              (css/explorer/budget.css). Without it they only fade, the scrim darker.
//
// Not gated: hover feedback (cheap, every tier has it), the spring graph (a canvas drawn once per
// click), the goo filter of the bubbles and the notification ears (it draws their shape), and the
// film slot's recording, none yet (it follows `entrances` through Isla.reduced()).
//
// The boot script, inlined first in <head> by build.sh, runs a ~2 ms benchmark and writes
// `data-framebudget` (the tier) and `data-framebudget-effects` on <html> before the first paint; CSS
// gates on them, and the classic scripts read them through Isla.allows(). At the load event this
// core refines the decision with a warm benchmark, then its governor steps effects down when frames
// stutter, and it remembers per device what stuttered. `?framebudget-tier=Full|High|Medium|Lite`
// forces a tier for the session (`=auto` clears it), `?framebudget-score=40` simulates a device and
// `?framebudget` opens its diagnostics panel.
//
// Sharing is on: a sampled page view (10%, at most once a week per browser) sends an anonymous
// performance report to framebudget.dev, and the calibration comes back from there (both allowed in
// the CSP's connect-src). Never under Global Privacy Control or Save-Data, nor once the visitor
// turns it off on /privacy (share.js). Disclosed on /privacy.
//
// Google Analytics rides along in this module, the one both pages load (analytics.js).
import { budget } from 'framebudget';
import { mountAnalytics, track, wireAnalyticsToggle } from './analytics.js';
import { shareOption, wireShareToggle } from './share.js';

// The effects are gated in CSS and read from the attributes, so declare them for the governor.
budget.configure({ uses: ['entrances', 'shimmer', 'blur'], share: shareOption() });
// The classic scripts send their events through this.
window.IslaAnalytics = { track };
mountAnalytics();

// This module runs before core.js publishes window.I18N, so the /privacy switches wait for every script.
document.addEventListener('DOMContentLoaded', () => {
  wireShareToggle(budget);
  wireAnalyticsToggle();
});
