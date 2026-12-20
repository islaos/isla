# Playground / Island

One clickable Isla island, built by composing the existing area components and act modules. Story: `Playground/Island` (full screen, desktop backdrop, island at the top). It runs in real time; the dev panel at the bottom is not part of Isla.

## What it covers

- Closed island: rest pill, media playing, workspace indicator, hover, click opens the hub.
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

## Cross-area fixes (the kit wins)

- One back button (kit CircleButton on the desk) replaces the app view's back, each app's own back and Settings' close X.
- One context menu component and one look for tiles, glances, rows and apps.
- One toast host, centred under the island, instead of per-area positions.
- Esc steps back one layer everywhere, including inside apps.
- Settings sidebar title padding adjusted when hosted.
- Kit `ContextMenu` no longer throws when an item's `action` is a string (the area menus use string actions).

## Backward-compatible extractions

`SpotifySurface`, `YtSurface`, `PanelPage`, `RestLayer` and `restProps` exports, `resultsOf(query, clips, list)`, function patches in `useHistory().send`, `Flier` `direct` and `to`, Discord and Telegram notification data.
