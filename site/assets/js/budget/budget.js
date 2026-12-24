// The page's device budget: starts framebudget's core, which keeps the boot script's decision current.
//
// What a device can afford is decided by framebudget (https://framebudget.dev), per effect. The pages
// work the same with any set of effects. The effects used, from the library's default registry:
//
//   entrances  all motion: the landing pill's springs, the tagline and the demos, the scroll reveal
//              (core/reveal.js), the sliding selection and the panel change of tabs (core/segmented.js,
//              core/tabs.js), view transitions (transitions.js, theme.js) and every CSS transition
//              and animation. Without it the page moves as under reduced motion and holds still.
//   shimmer    the loops that run on their own: the pill's music wave and the frame rate lanes.
//   blur       blur used to bridge a change: the pill's content (island/) and the copy button's
//              icon and label (ui/copy.css). Without it they only fade.
//
// Not gated: hover colours and press feedback, which every tier has.
//
// The boot script, inlined first in <head> by build.sh, runs a ~2 ms benchmark and writes
// `data-framebudget` (the tier) and `data-framebudget-effects` on <html> before the first paint; CSS
// gates on them, and the classic scripts read them through Motion.allows() (core/motion.js). At the load event this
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
import { watchDemo, watchSections } from './reach.js';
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
  watchSections();
  watchDemo();
});
