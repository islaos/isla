# Screens brief (shared by every design slice)

Temporary working brief for the "every Isla screen in Storybook" batch. The
orchestrator removes it before merging.

## Goal

design.islaos.org (this `storybook/`) becomes the single design reference
for all of Isla: every screen, every flow, every state, built on one kit of
base components. A different model will later implement the QML to match the
stories exactly, so the stories are the spec. You are not just transcribing
today's Isla: improve its UI and UX where it is weak (hierarchy, spacing,
alignment, motion, press feedback, empty and loading states, keyboard
focus), using your design skills (emil-design-eng, apple-design, animate,
choreograph, gestures, review-animations, web-design-guidelines). Keep
Isla's identity: the island (pill) that grows into everything, black sheet
in Dark, the shell's own tokens, fonts and springs.

## Sources to read (read-only, never edit them)

- Today's Isla, the truth of what exists: the shell in this worktree,
  `shell/` (layout in `AGENTS.md`, table "Layout"). `shell/ui/` has the
  shared widgets (CircleButton, Reveal, Spring, Glyph...).
- Screenshots of the real Isla: `screenshots/` at the repo root.
- Older HTML mocks, many already approved designs (`*-final` folders, with
  SPEC.md): `../mocks/` beside the checkout (home-hub, os-shell,
  light-final, calendar-final, slack-final, spotify-final, whatsapp, files,
  files-drive, gestures-final, identity-final, icons). Use them as input;
  where a mock and the shell disagree, the shell is what ships today and
  the mock is a proposal: pick the better one and say why.
- What is already in Storybook: `storybook/README.md` (how stories work,
  the clock, `useHistory`, `useSpringOf`, spec.json convention),
  `storybook/src/theme/` (tokens via `useIslaTheme()`, CSS vars
  `--isla-<token>`), `storybook/src/motion/spring.js`,
  `storybook/src/pill/` (the pill pilot: IslaShape, states, motion).

## Layout and ownership (decided, do not change)

```
storybook/src/
  foundations/   existing (tokens, spring)
  kit/           base components, owned by the kit slice only
  pill/          existing pill pilot, owned by the kit slice
  shell/         island open/closed, home hub, launcher, context menu
  settings/      Settings app and Control center
  messaging/     WhatsApp, Slack, Discord, Telegram
  media/         Spotify, YouTube Music
  notifications/ banners, history, notification glance
  calendar/      Calendar app and glance
  files/         Files app and Viewer
```

- Only edit your own folders. Never edit `kit/`, `theme/`, `clock/`,
  `motion/`, `.storybook/` unless you are the kit slice. If you need a
  primitive the kit lacks, build it inside your folder under `parts/`
  and list it in your report as a kit candidate.
- Story titles: `Kit/<Component>`, `Shell/<Screen>`, `Settings/<Screen>`,
  `Apps/<App>/<Screen>`, `Notifications/<Screen>`, and so on.
- For every screen: one story per state (static, deterministic), a
  `Flow` story that plays a scripted history (`useHistory` with `{at,
  state}` steps, so every frame is linkable with `islaTime`), and an
  `Interactive` story where clicks, hover, right click and keyboard work.
- Every area gets a `README.md` with two sections: "Spec" (sizes, spacing,
  tokens, motion values, each with its source `file:line` in `shell/` or
  marked "proposed") and "Changes from today's Isla" (each change and why).
  Areas with numbers worth diffing get a `*.spec.json` like the pill.

## Rules

- React 19 + plain CSS (CSS modules or inline style objects with the
  `--isla-*` vars). No new npm dependencies.
- Colors only from theme tokens; fonts from `useIslaTheme().fonts`. Both
  Dark and Light must look right (toolbar switch).
- Motion: springs through `storybook/src/motion/spring.js`; tweens
  replayed from history time, never wall-clock `setTimeout` animations,
  so a frozen `islaTime` always shows the same frame.
- Quality gates (`nix run .#quality-fast` from the worktree root):
  `.js` file names kebab-case (`.jsx` components PascalCase is fine),
  functions at most 60 lines, at most 10 loose files per directory,
  every source file starts with a one-line comment saying what it is.
- Engineering text in English; UI copy may be English (Isla's UI is
  English). Never write em dashes or en dashes anywhere.
- The site is public and the repo is private: never link to GitHub or
  code, never show personal names, emails or real people. Use fictional
  contacts and content.
- Verify: `cd storybook && npm run build` must pass; check your stories
  in a fresh headless `agent-browser` session (never a Chrome profile)
  against `npx http-server dist -p <free port>` or `npm run dev -- --port
  <free port>`, Dark and Light, no page errors. Stop your server and
  close the browser when done.
- Never commit, never touch git. The orchestrator commits.
