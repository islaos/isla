# Try it

How the landing page embeds the live Storybook desktop, with paths relative to `site/`.

The `#try` section embeds the Storybook story `Playground/Demo` (id `playground-demo--demo`) from `storybook/`: the real Isla island over a painted wallpaper, with a hint bar instead of the developer panel. A story, not a copy bundled into `site/`: the island code stays in one place, the story is built and tested with the design system, and the page only pays for it when a visitor gets there.

- `assets/js/respiro/try.js` creates the frame only when the stage comes within 600px of the viewport (or on the Try it click when the browser asks to save data), so the design system's bundle loads for nobody who does not scroll there. It scales a 1200x720 desk to the 5:3 stage with a transform, shows a spinner until the story posts `{type:'isla-demo-ready'}` and offers "Try again" after 20 s without it. Posters (light and dark) stand in until then.
- Messages: the story posts `isla-demo-ready` to its parent; the page answers with `{type:'isla-theme', theme}` (on ready and on every `data-theme` change). The page checks `event.origin` and `event.source` against the frame; the story accepts only its parent, from `https://islaos.org` or `localhost` / `127.0.0.1` on any port. Nothing sensitive crosses.
- Keyboard: the frame only gets keys after a click in it (a click on Try it focuses it for the visitor). The hint bar says "Click the desktop to use the keys" while the frame is not focused. Fullscreen (`requestFullscreen` on the stage, hidden where unsupported) asks for `navigator.keyboard.lock(['Escape'])` so Esc keeps stepping back inside Isla; the Exit button always leaves.
- Below 900px wide (phones, small tablets) the stage stays a poster and a note says to open the page on a computer; no frame is created, and the page does not scroll sideways.
- The frame is `sandbox="allow-scripts allow-same-origin"` with `referrerpolicy="no-referrer"`.
- The embed origin is `https://design.islaos.org`; on `localhost` / `127.0.0.1` it is `http://<host>:8816`. Test locally: in `storybook/` run `npm run build`, serve `dist/` with `python3 -m http.server 8816 -d dist`, build and serve the site on any other port.
- CSP: `build.sh` allows `frame-src https://design.islaos.org`. Storybook's `public/_headers` sets `Content-Security-Policy: frame-ancestors 'self' https://islaos.org` in place of `X-Frame-Options: SAMEORIGIN` (the old header would block the embed).
- Deploy order: deploy `storybook/` (design.islaos.org) first, since the page embeds a story id and a framing policy that only exist after that deploy; then deploy the site. Until then the stage shows its poster and, after 20 s, "Try again".
