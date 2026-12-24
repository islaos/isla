# Motion

How things move on the site.

Tokens are in `assets/css/respiro/motion/tokens.css`; never write a curve or a
duration by hand. Enter with `--ease-out`, move on screen with
`--ease-in-out`, never ease in. Press 120 ms, colour 150 ms, UI 220 ms, panels
280 ms. Only `transform` and `opacity` (the segmented pill's `clip-path` and
the tabs' height are the two exceptions). Keyboard actions do not animate.
Every effect works with `entrances` off and under reduced motion.
