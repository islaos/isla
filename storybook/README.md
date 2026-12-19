# Isla Storybook

Isla's component reference: each widget and view of the shell as a React
story, drawn on the shell's own theme tokens and moved by a port of its
spring. It is the target the shell is held to. A component is designed and
tuned here first, where a change is a reload, and the QML is written (or
fixed) to match it; an agent checks the shell against a story's spec
instead of guessing from screenshots. An area of the repo (see
`docs/areas/README.md`).

## Run

```sh
cd storybook
npm ci
npm run dev          # http://127.0.0.1:6106
```

`nix build .#storybook` builds the static site from a clean tree (also the
`storybook` flake check and CI's `storybook` workflow).

## Deploy

The built site is public at https://design.islaos.org, a Cloudflare
static-assets Worker (`isla-design`, `wrangler.jsonc`) with no Worker code.
Deploys are manual, never from CI. From `storybook/`:

```sh
wrangler deploy --dry-run   # builds dist/ through `npm run build`
wrangler deploy
curl -sI https://design.islaos.org/ | head -1
```

`public/_headers` lands in `dist/` and sets HSTS, `nosniff`, the referrer
policy and same-origin framing (the manager frames `iframe.html`). The page
is public and the repo is private: stories never link to code or GitHub.

## What is shared with the shell

Nothing is copied. `.storybook/isla-shell.js`, a Vite plugin, serves the
shell's sources to the stories:

- `@shell/...` resolves to `shell/`. QML `.pragma library` scripts load as
  ES modules (`.import` lines become imports, top-level names are
  exported), so `src/theme/tokens.js` resolves the built-in Dark and Light
  themes with the shell's own `builtins.js`, `resolve.js` and `derive.js`.
- `virtual:isla-palette` is the palette's default brand roles from
  `ThemeColors.qml`, and `virtual:isla-fonts` the font names from
  `Theme.qml`.

The fonts themselves are not bundled: the browser uses the ones installed
with Isla (TeX Gyre Heros, JetBrainsMono Nerd Font).

## Time and motion

Every story runs on one story clock (`src/clock/clock.js`), shown as the
timeline bar under the story: play, pause, scrub, slow down to 0.1x, and
"copy frame link", a URL with `globals=islaTime:<seconds>` that always
opens on the same frame. Nothing animates on the wall clock or with CSS
transitions.

A component's state is a history (`src/clock/history.js`): a scripted list
of `{at, state}` changes plus whatever the viewer does (`send(patch)`
records a change at the current time and drops the script after it). Its
springs (`useSpringOf`) replay that history with Isla's NativeSpring in
closed form (`src/motion/spring.js`, a line by line port of
`packages/isla-motion/src/spring.cpp`), so a frame is a pure function of
the history and the time.

## Layout

|Path|What|
|---|---|
|`.storybook/`|Storybook's config, the decorator every story renders in (theme toolbar, timeline) and the shell plugin|
|`src/theme/`|the tokens and the `IslaTheme` provider (`--isla-<token>` CSS variables, `useIslaTheme()`)|
|`src/clock/`|the story clock, histories and the timeline bar|
|`src/motion/`|the spring|
|`src/foundations/`|stories of the tokens and the spring|
|`public/`|`_headers` for the deployed site|
|`src/pill/`|the pill: its shape, states, transitions and `pill.spec.json`|

## Writing a story

Use the `--isla-*` variables, never literal colors; drive every motion
through `useHistory` and `useSpringOf`; give each state its own story and
each tunable number an arg. Next to the component, a `*.spec.json` states
the target in numbers (sizes, radii, spring parameters per state), with
where each came from in the shell, so an agent can diff the shell against
it.
