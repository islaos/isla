# Device budget

How framebudget decides which effects a visitor's device gets, with paths relative to `site/`.

[framebudget](https://framebudget.dev) (`framebudget` on npm, pinned by
`package-lock.json`) decides per device which effects the page can afford;
`assets/js/budget/budget.js` lists them in its header. All three are from
the library's default registry:

| Effect | Here |
|---|---|
| `entrances` | the page's motion: the pill's springs and state changes, the tagline's reveal, smooth scrolling, every transition and animation; without it the page moves as under reduced motion and holds still, the tagline lit |
| `shimmer` | the loops that run on their own, like the music wave in the pill; without it they hold still |
| `blur` | the pill's content revealing out of a blur; without it it only fades |

The boot script, inlined first in `<head>` by `build.sh` (its hash is in
the CSP), runs a ~2 ms benchmark and writes `data-framebudget` (the tier)
and `data-framebudget-effects` on `<html>` before the first paint. CSS
gates on them next to the reduced-motion rules
(`html[data-framebudget]:not([data-framebudget-effects~='blur']) ...`),
(`assets/css/respiro/motion.css`), and the classic scripts through
`Respiro.allows(effect)` and `Respiro.still()` (`respiro/island.js`),
which is also true without `entrances`. At load the core refines the decision with a warm benchmark,
then its governor steps effects down when frames stutter and remembers
per device what stuttered. `?framebudget-tier=Full|High|Medium|Lite`
forces a tier for the session (`=auto` clears it),
`?framebudget-score=40` simulates a device and `?framebudget` opens the
diagnostics panel.

Sharing is on (`share: true`): a sampled page view (10%, at most once a
week per browser) sends an anonymous report to framebudget.dev, and the
core fetches its calibration from there at most once a day; both are in
the CSP's `connect-src`. Never under Global Privacy Control or Save-Data.
`assets/js/budget/share.js` keeps a visitor's refusal (`islaos-share` in
localStorage, set by the switch on `/privacy`) and passes `share: null`
then. Disclosed on `/privacy`.
