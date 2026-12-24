# Shell screens

The shell area puts the island's own screens in Storybook under `Shell/<Screen>`: the closed island at rest, the hub it opens into, the app it launches, the launcher, the button layouts with their click effect, the right click menus, and the whole shell in one live story. Every screen is built from the kit (`src/kit`) and the pill's motion (`src/pill`, `src/motion/spring.js`). Every state is a history of `{at, state}` steps, so any frame can be linked with `&globals=islaTime:<s>`. All people, apps and content are fictional.

## Stories

| Story | What it shows |
|---|---|
| Shell/Closed | Minimal, Workspaces, Media, InUse, MicMuted, StatusGlyphs, Busy, Flow, Interactive |
| Shell/Hub | Full, StatusCaption, NoMedia, ManyGlances, TwoAppRows, Expanded, EmptyHistory, DoNotDisturb, NoTray, Minimal, RightClick, Flow, Interactive |
| Shell/Buttons | Layouts (every button row at its real size and gap), ClickEffect (each pressed in turn), Interactive |
| Shell/Launch | Notes, Mail, Chat, Calendar (the island as an app), Flow (tile to island and back), Scrub (the flight frame by frame), Interactive |
| Shell/Launcher | Suggestions, Search, NoMatch, Calculator, CalculatorUnfinished, Emoji, EmojiSearch, Clipboard, ClipboardEmpty, Flow, Interactive |
| Shell/Flows | ClosedToApp, SearchToApp, RightClick (menus, quit, mute, toast), Interactive (the whole shell) |

The Interactive stories take the pointer and the keyboard: click, hover, right click, Tab and the arrows, Enter, Escape, `/` on the rest island for the launcher.

## Layout

| Folder | Holds |
|---|---|
| closed/ | `ClosedIsland`, `RestRow`, `rest-model.js` (what the rest row shows and its width) |
| hub/ | `Hub` (the sheet), `hub-layout.js` (each section's y, height and delay), `parts/` (HubTop, MediaCard, GlanceTiles, AppGrid, Tools, Notifications, Section, use-roving) |
| launch/ | `Island` (the shape sized by PillMotion's springs), `AppView` (the app in the island), `Flier` (the icon's flight) |
| launcher/ | `Launcher`, `LauncherBodies`, `launcher-model.js` (modes, results, heights, keys) |
| flows/ | `Shell` (every view in one island), `ShellStory`, `shell-actions.js` (menus and patches), `shell-act.js` (event handlers) |
| data/ | `fixtures.js` (fictional content), `shell-state.js` (the base state every story patches) |

`shell.spec.json` holds the numbers below for diffing.

## Spec

"Proposed" means the shell has no such part or value today.

### Closed island

| Value | Mock | Source |
|---|---|---|
| body | h 32, r 16, pad 16, items 8 apart | shell/glances/home/RestForm.qml:34-66 |
| workspace chip | 16 disc on fillHover, 11 bold, pad left 10 beside it | shell/glances/home/RestForm.qml:48-57 |
| workspace strip | 20 px cells 1 apart, 13 px, the accent lens on a 0.36 / 0.72 spring | shell/glances/home/WorkspaceStrip.qml:20-123 |
| empty workspaces in inkFaint, urgent on attentionTint | | proposed |
| media slots | 28 each, art 20 | shell/glances/home/MediaSlot.qml:14-28 |
| status glyphs | 13 px, 7 apart | shell/glances/home/StatusGlyphs.qml:16-19 |
| in-use dots | 6 px, 4 apart, 4 lead; recording danger, mic attention, camera success, screen accent | shell/glances/home/privacy/InUseDots.qml:23-84 |
| width change | 320 ms OutCubic, the body following | shell/glances/home/MediaSlot.qml:14-28 |
| rest row fade on open, close | out 110 ms; in 180 ms after 160 ms | proposed |

### Hub

| Value | Mock | Source |
|---|---|---|
| sheet | 420 wide, radius 34, pad 16, sections 12 apart, inset 12 | shell/panel/ExpandedView.qml:30-31, 129-130 |
| header | 50; the time 30 bold, a caption line | shell/panel/PanelHeader.qml:16-75 |
| status | three 40 circles 8 apart; network and bluetooth `on`, volume with its level ring | shell/panel/StatusButtons.qml:27-75 |
| status caption | the hovered button's state replaces the date line | proposed |
| media card | 106 high, art, titles, transport 34 / 40 / 34 two apart, seek bar that lifts under the pointer | shell/panel/MediaCard.qml:25-227, MediaSeekBar.qml:46-92 |
| glance tiles | 48 high, radius 16, three columns 8 apart, name 11 inkDim over value 13 bold | shell/panel/hub/HubTile.qml:33-92, HubGrid.qml:24-39 |
| glance overflow | two rows at most, the rest in a "+N" tile | proposed |
| glance value glyph | a 13 px glyph in the glance's tone | proposed (the shell draws each glance's own mini) |
| apps | 32 circles 8 apart on a raised pill, inset 4, radius min(h/2, 20), wraps to new rows | shell/panel/hub/AppGrid.qml:33-50 |
| app badge | 16 high, 10 bold | proposed (the shell's is 21, AppGrid.qml:160-164) |
| running dot | 4 px inkDim 5 above the bottom, fades 160 ms | shell/panel/hub/AppGrid.qml:85-181 |
| tray and tools | tray pill inset 8, 30 buttons 2 apart with 18 icons; tools 32, 4 apart | shell/panel/TrayRow.qml:29-178, shell/panel/hub/PanelTools.qml:78-131 |
| features dot | 6 px accent, 4 in | shell/panel/hub/PanelTools.qml:104-112 |
| notifications | header 40, rows 52, 6 below | shell/notifications/NotificationHistory.qml:28-36, 65 |
| notification row | radius 16, summary 13 bold, body 12 inkDim, time 11; 22 px dismiss on hover or focus | shell/notifications/NotificationHistory.qml:155-259 |
| sender avatar | 32 at x 10 | proposed (today the app icon) |
| history head buttons | 30 quiet, 4 apart | proposed |
| empty history | one row's room with a quiet line | proposed |
| reveal | each section in after its delay (header 70, status 110, media 140, glances 150, apps 160, tools 170, notifications 200 ms), 300 ms OutCubic, from 0.97, blurred in motion; out 130 ms InQuad | shell/panel/ExpandedView.qml:143-274, shell/ui/Reveal.qml:18-37 |
| island size | the growing pair (width 0.44 / 0.74, height 0.5 / 0.72) out, the shrinking pair back | shell/pill/PillMotion.qml:70-85 |

### Launch

| Value | Mock | Source |
|---|---|---|
| island as an app | 560 x 420, radius 28, inset 10 | shell/apps/web/WebAppView.qml:41-70 (size proposed) |
| app header | 40 icon at (20, 20), 34 quiet buttons 4 apart | proposed |
| header, list reveal | 120 and 170 ms | proposed |
| icon flight | spring 0.52 / 0.82 from the hub tile (or the launcher row) to the header and back | proposed |
| closing straight to rest | the icon fades in place instead of flying to a hub that is not there | proposed |

### Launcher

| Value | Mock | Source |
|---|---|---|
| island | 580 wide, radius 28 | shell/launcher/LauncherView.qml:28-40 |
| field | 48 high, radius 20, pad 0 8 0 16, gap 12, text 15, placeholder 13 | shell/launcher/LauncherField.qml:9-70 |
| mode chips | 32, 4 apart, the active one toggled | shell/launcher/ModeChip.qml |
| modes | `=` calculator, `:` emoji, `>` clipboard | shell/launcher/modes.js:5-9 |
| result rows | 52 high on a 56 pitch, at most 7, inset 8 | shell/launcher/LauncherView.qml:122-156 |
| selection | the highlight slides on a 0.3 / 0.82 spring | shell/launcher/LauncherView.qml:180 |
| selected row's action words | trailing, faded in | shell/launcher/apps/AppRow.qml:96-124 |
| calculator | one 60 row with the expression over the answer | shell/launcher/LauncherView.qml:122-156 |
| emoji grid | 8 columns, 68 pitch, 60 cells, 4 rows | shell/launcher/LauncherView.qml:122-156 |
| clipboard | 56 rows on a 60 pitch, at most 6 | shell/launcher/LauncherView.qml:122-156 |
| key hints | one 24 px line under a body with a selection | proposed |
| reveal | field 40 ms, body 90 ms | proposed |

### Menus and toasts

| Value | Mock | Source |
|---|---|---|
| context menu | the kit's ContextMenu: 236 wide, 32 rows, placed at the pointer and kept on the desk | shell/ui/ContextMenu.qml, shell/ui/MenuPanel.qml |
| menus per target | app, glance, tray, notification, launcher result, clip; a header naming the target; destructive items last in danger | proposed (today only the tray has a menu) |
| toast | the kit's Toast, at the foot of the island, 2.6 s; 5.6 s with Undo | shell/control/parts/CardToast.qml:25-72 |

## Changes from today's Isla

- **Right click everywhere.** Apps, glances, tray icons, notifications, launcher results and clipboard entries each get a context menu with a header naming the target and the destructive action last in red. Today only the tray has one, through the app's own menu, so the hub's other objects can only be clicked.
- **Actions confirm, and the risky one can be undone.** Clear all, mute, unpin, pin and every launcher run confirm with a toast at the island's foot; Clear all offers Undo for 5.6 s, since a one-click wipe of the history was the riskiest action in the hub.
- **The launch has a shared element.** The app's icon leaves its hub tile (or its launcher row) and lands in the app header while the island grows, and flies back on close. It ties the island's growth to the thing clicked, so the change of view reads as one motion. Closing straight to rest fades the icon in place rather than flying it to a hub that is gone.
- **Escape walks back one level.** App to hub, hub to rest, launcher to rest. Enter on the rest island opens the hub and `/` opens the launcher, so the whole shell works from the keyboard.
- **The rest row comes back late.** It leaves in 110 ms but returns only once the island is nearly closed (160 ms delay, 180 ms in), so it never squeezes into a body still shrinking.
- **Glances fold after two rows.** More than six glances fold into a "+N" tile, so the hub's height stays bounded and the apps never drop below the fold.
- **Glance values lead with a tinted glyph.** It gives each tile a quick visual anchor at 48 px, where today's mini graphics are too small to read.
- **Status buttons explain themselves.** Hovering or focusing one shows its state ("Network: Home 5G", "Volume 62%") in the header's date line, so a toggle is never a guess.
- **Smaller app badges.** The shell's 21 px badge covers most of a 32 px app glyph; the hub uses a 16 px badge offset further out, so Chat and Mail stay recognisable with unread counts.
- **Notifications show who, not which app.** The sender's avatar replaces the app icon, since the app is already in the summary line.
- **An empty history keeps its room.** One quiet line ("You are all caught up.", or under Do not disturb "New notifications wait here quietly.") instead of the section collapsing to its header, so the hub does not jump when the last notification goes.
- **The launcher teaches its modes.** The mode chips sit in the field, the placeholder names the prefixes, an empty search suggests `=` to calculate, and a key hint line under each body says what Enter and the arrows do.
- **The selection slides.** The launcher's highlight moves between rows on a spring instead of jumping, so fast arrowing stays readable.
- **Clipboard entries can be forgotten.** Delete removes the selected entry, and its right click menu has Forget.
- **One press feel.** Every button, tile and row presses with the kit's spring, scaled per footprint (see `src/kit/README.md`).
