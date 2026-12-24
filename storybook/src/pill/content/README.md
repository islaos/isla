# Pill content

What sits inside the pill.

`Rows.jsx` has the pager's rows: Home at rest (RestForm) and the notification banner. `NowPlayingCard.jsx` is the open view. `bits.jsx` has the small shell/ui pieces (Glyph, Artwork, Waveform, LifeRing). `measure.js` measures text with the theme font on a canvas. That gives the springs the same numeric targets as Qt's implicit widths.

<!-- pages:start -->

## Files

- `NowPlayingCard.jsx`: The open view: shell/glances/media/NowPlayingCard.qml (420 x 240, r34), its head, now playing box and foot each revealed in turn.
- `Rows.jsx`: The pager's rows: Home at rest (the clock, with the art and wave slots while music plays) and a notification banner, ported from shell/glances.
- `bits.jsx`: The small shell/ui pieces the pill's rows use: Glyph, Artwork, Waveform and the notification's LifeRing, in story time.
- `measure.js`: Text widths measured with the theme's font, and the rows' implicit sizes built from them, so the springs get numeric targets as Qt's layouts give.

<!-- pages:end -->
