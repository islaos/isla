# Playground / Island

One clickable Isla island, built by composing the existing area components and act modules. Story: `Playground/Island` (full screen, desktop backdrop, island at the top). It runs in real time; the dev panel at the bottom is not part of Isla.

## What it covers

- Closed island: rest pill, media playing, workspace indicator, click opens the hub. Hover does nothing by default; Settings > Island > On hover set to Expand makes the resting pill open to its full form under the pointer (the pref is read live from the island's own Settings; Pin expanded pill keeps it open).
- Right click on the pill opens the Home menu at the pointer, as `PillInput.qml` does: Edit glances, Do not disturb, Pin expanded pill, Notifications, Island settings (`pill-menu.js`, from `glances/home/HomeGlance.qml`). Over a notification glance it opens that glance's menu (Reply, Mark as read, Mute, settings, Dismiss). Middle click jumps to Home: a notification glance leaves, the resting pill is already there. The browser's own menu never shows on the island.
- Hub: every tile opens with the real launch motion (WhatsApp, Slack, Discord, Telegram, Spotify, YT Music, Calendar, Files, Settings). One back button on the desk returns to the hub.
- Right click on tiles, glances and rows opens one context menu.
- Launcher: search, calculator (`=`), emoji (`:`), clipboard (`>`), and running a result.
- Notifications from the dev panel, one per kind: shown in the pill, click goes through to the app, right click then Reply opens the banner, Clear all in the hub offers Undo.
- Control center and Settings, with a live Dark/Light switch that restyles the whole island.
- Esc closes exactly one layer at a time: menu, the app's innermost layer, the app, the hub or launcher, a notification.

## Shortcuts

| Keys | Action |
|---|---|
| Alt+L, or tap Meta | Launcher |
| Alt+I, or double tap Meta | Hub toggle |
| Alt+V, Meta+V | Clipboard |
| Alt+C, Meta+C | Control center |
| Alt+Comma, Meta+Shift+Comma | Settings |
| Enter or Space on the pill | Open the hub |
| `/` on the pill | Open the launcher |
| Esc | Close one layer |

Use the iframe URL (`iframe.html?id=playground-island--island`) if the Storybook manager captures a shortcut.

## Demo mode (`Playground/Demo`)

The same island for visitors, embedded by the landing page (`site/`, section Try it). Story `Playground/Demo`, id `playground-demo--demo`; embed it with `iframe.html?id=playground-demo--demo&viewMode=story&globals=islaTheme:light` (or `dark`), which has no Storybook chrome. `Playground/Island` and its dev panel are unchanged.

- `Playground` takes `demo`. It paints a wallpaper (`public/demo/wallpaper-light.webp` and `-dark.webp`, copies of the site's `horizon-*-2400.webp`: update both when the art changes) and replaces the dev panel with `DemoHints` (`Demo.jsx`): a status line, the Alt shortcuts (Option on a Mac) for launcher, hub, control center and settings, "Send me a message" (cycles `demoKinds`) and "Start over".
- A first message arrives by itself 4.5 s after the desk has been on screen (60% visible, tab visible) and the island is resting; it never fires into an open view.
- The hint bar says "Click the desktop to use the keys" while the frame does not have focus (an embedded frame gets keys only after a click).
- Host messages (`useDemoHost`): the story posts `{type:'isla-demo-ready'}` to `window.parent` on mount and accepts `{type:'isla-theme', theme:'light'|'dark'}` only from its parent and from `https://islaos.org` or `localhost` / `127.0.0.1`. The theme follows the landing page live.
- `public/_headers` lets `https://islaos.org` frame the site (`frame-ancestors 'self' https://islaos.org`). Deploy this before the landing page that embeds it.

## Cross-area fixes (the kit wins)

- One back button (kit CircleButton on the desk) replaces the app view's back, each app's own back and Settings' close X.
- One context menu component and one look for tiles, glances, rows and apps.
- One toast host, centred under the island, instead of per-area positions.
- Esc steps back one layer everywhere, including inside apps.
- Settings sidebar title padding adjusted when hosted.
- Kit `ContextMenu` no longer throws when an item's `action` is a string (the area menus use string actions).

## Backward-compatible extractions

`SpotifySurface`, `YtSurface`, `PanelPage`, `RestLayer` and `restProps` exports, `resultsOf(query, clips, list)`, function patches in `useHistory().send`, `Flier` `direct` and `to`, Discord and Telegram notification data.
