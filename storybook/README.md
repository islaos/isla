# Isla Storybook

Isla's component reference: the shell's widgets and views as React stories, public at design.islaos.org.

The stories are the design reference: when a component's look or motion is in
question, its story and `*.spec.json` are the target. Tune the story first, where
a change is a reload and not a rebuild of the shell, then make the QML match it.
Tokens and fonts come from the shell's own files and motion is a port of its
`NativeSpring`, so stories do not drift from the shell's theme. Every story runs
on one story clock, so a frame can be linked. This is an [area](../docs/areas/README.md)
of the repo.

- [Design](DESIGN.md): what is shared with the shell, story time, writing a story.
- [`src/kit`](src/kit/README.md): the base components the screens are built from.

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
policy and framing by itself and islaos.org only (the manager frames
`iframe.html`, and the landing page embeds a story). The page
is public and the repo is private: stories never link to code or GitHub.

<!-- pages:start -->

## Modules

- [`src/calendar/`](src/calendar/README.md): The calendar in the island: the glance in the pill and in the hub, the card it opens into, the app (week, agenda, month), an event's detail, quick add, the event form, the recurring scope sheet, delete with undo, the event's right click menu, and the meeting cards (reminder, waiting, call).
- [`src/files/`](src/files/README.md): The file manager in the island: the glance in the pill (a picture at rest), the app (sidebar, path bar, grid and list, search, selection, rubber band, drag and drop, rename, delete with undo, the right click menus, Properties, the Trash, Google Drive and the backup disk), and the Viewer a picture or a video opens into.
- [`src/installer/`](src/installer/README.md): A Storybook mock of the v1 graphical installer of islaOS.
- [`src/kit/`](src/kit/README.md): The kit is the set of base components every Isla screen in this Storybook is built from.
- [`src/media/`](src/media/README.md): The island's two music players, Spotify and YouTube Music, each drawn as its own family.
- [`src/messaging/`](src/messaging/README.md): WhatsApp, Slack, Discord and Telegram in the island, drawn as one family: the same panel, list card, chat row, bubble or flat message, composer, reactions, hover toolbar, typing dots, switcher, call card and placeholders, with each app's own parts on top (Slack's workspace, channels and threads; Discord's servers, channels, members and voice; WhatsApp's status and calls; Telegram's folders, channels and Saved Messages).
- [`src/notifications/`](src/notifications/README.md): A notification's whole life in the island: glance, banner, reply and history.
- [`src/pill/`](src/pill/README.md): The pill is the island hanging from the top edge, mocked here as a fidelity reference of the Quickshell pill in `shell/`.
- [`src/playground/`](src/playground/README.md): One clickable Isla island, built by composing the existing area components and act modules.
- [`src/session/`](src/session/README.md): The Isla login screen (the greeter) and the lock screen, drawn as one card on the wallpaper in the visual language of `shell/lock/`.
- [`src/settings/`](src/settings/README.md): The Settings app (sidebar and every page) and the Control center (front page, its tiles and sliders, and every page behind them), with the Bluetooth pairing card, right click menus, keyboard focus, and the loading, error and empty states of each place that waits on a service.
- [`src/shell/`](src/shell/README.md): The shell area puts the island's own screens in Storybook under `Shell/<Screen>`: the closed island at rest, the hub it opens into, the app it launches, the launcher, the button layouts with their click effect, the right click menus, and the whole shell in one live story.

## Small folders

- `public/`: Files copied into the built site: the response headers and the demo wallpapers.
- `src/clock/`: The story clock, state histories and the timeline bar.
- `src/foundations/`: Stories of the theme tokens and the spring.
- `src/motion/`: A JavaScript port of the shell's spring.
- `src/theme/`: The theme tokens, the `IslaTheme` provider and the scroll bar style.

<!-- pages:end -->
