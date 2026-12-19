# Settings

The Settings app (sidebar and every page) and the Control center (front
page, its tiles and sliders, and every page behind them), with the Bluetooth
pairing card, right click menus, keyboard focus, and the loading, error and
empty states of each place that waits on a service.

## Stories

| Title | Stories |
|---|---|
| `Settings/App` | Network, Bluetooth, Sound, Displays, Power, Games, Location, Appearance, Wallpaper, Lock and idle, Focus, Keyboard, Privacy, Island, Mail, Features, About; Network password, Location manual, Privacy off, Mail no rules, Features no match, Sidebar menu, Keyboard focus, With toast |
| `Settings/Control center` | Front, In use, Tile menu, Tile focus, Network, Password, Password refused, Details, Wifi off, Bluetooth, Bluetooth scan, Sound, Sound pick, Display, Power, Wallpaper |
| `Settings/Pairing` | Confirm, Authorize, Service, Pin code, Passkey, Display passkey, Arming |
| `Settings/States` | Wifi loading, Wifi error, Wifi empty, Brightness error, Brightness loading, Bluetooth nothing found, Bluetooth off, Sound no apps, About loading, About error, Keyboard loading, Location loading, Location error |
| `Settings/Flows` | Open and navigate, Toggle, Wifi with password, Pair Bluetooth |
| `Settings/Interactive` | From rest, Control center, Settings app |

`Interactive` keys: at rest `Enter` opens Settings and `C` the Control
center. In the app, `Tab` walks the sidebar then the page, `Up` and `Down`
move in the sidebar, `Enter` opens. In the Control center, arrows move
between tiles, `Space` toggles, `Enter` opens the tile's page. `Esc` closes
one layer at a time (a Control center page goes back to the front, the
pairing card declines, anything else goes to rest). Right click a sidebar
item or a tile for its menu.

## Layout

```
settings/
  *.stories.jsx   the six story files
  app/            SettingsApp, Sidebar, page-registry, pages/ (one per section)
  control/        the card, its head, the front page, In use, model, pages/
  pairing/        the pairing card and its copy per kind
  flows/          SettingsShell (the stage), SettingsStory, menus.js
  data/           fictional fixtures, the state, every action (settings-act.js)
  parts/          pieces shared here (kit candidates, see below)
```

## Spec

Sources are `shell/` paths. "Proposed" means new here. Numbers worth diffing
are in `settings.spec.json`.

### Island sizes

| What | Value | Source |
|---|---|---|
| Settings app | 1000 x 660, radius 28 | `apps/settings/SettingsAppView.qml:29`, `:30`, `:67` |
| Control center card | 420 wide (640 for wide pages), radius 34 | `control/ControlView.qml:59`, `:143` |
| Pairing card | 420 wide, radius 34, padding 24 20 20, sections 16 apart | `pairing/PairingView.qml:13`, `:121`, `:123` |
| Desk in stories | 1120 x 730, scaled to fit the canvas | proposed |

### App

| What | Value | Source |
|---|---|---|
| Sidebar | 240 wide at 12 in, radius 16, pad 8 | `apps/settings/SettingsFrame.qml:11`, `:81` |
| Sidebar title row | 40 high, sticky while the list scrolls | `apps/settings/side/Sidebar.qml:48`, sticky proposed |
| Sidebar item | 32 high, radius 8, glyph 18 in a 20 slot, 13 px `inkDim` | `apps/settings/side/SideItem.qml:9`, `:25`, `:33` |
| Selection slide | 240 ms | proposed |
| Main | padding 24 28, heading 24 bold on a 32 line, content at y 80, pages at most 640 | `apps/settings/SettingsFrame.qml:11` to `:12`, `:137`; 28 and 80 proposed |
| Group | radius 22, pad 8, caption 12 px at 12 in | `control/parts/Group.qml:21` |
| Setting line | at least 48 high, text at 48 in, glyph slot 24 | `settings/SettingRow.qml:25` |
| Slider row | at least 48 high, 24 icon, link button 136 | `control/parts/SliderRow.qml:39`, `:46`; 136 proposed |

### Control center

| What | Value | Source |
|---|---|---|
| Head | at least 40 high, back or glyph in a 40 circle, gap 12 | `control/ControlHead.qml:7`, `:37`, `:45` |
| Tile | 88 high, radius 22, glyph 20, title 13, state 12 | `control/tiles/Tile.qml:28`, `:32`, `:133` |
| Tile chevron | 28 wide, glyph 16 | `control/tiles/Tile.qml:64` says 32; 28 proposed |
| Tile face change | 160 ms | proposed (`Tile.qml:39` fades the fill in 120) |
| Big button (power) | 80 high, radius 16 | `control/power/BigButton.qml:33`; radius 14 at `:45`, 16 proposed |
| Page stack | 12 between groups | `control/ControlPage.qml:87` |

### Pairing

| What | Value | Source |
|---|---|---|
| Arm delay | buttons take input 0.6 s after the card opens | `pairing/PairingView.qml:148` |
| Timeout | 30 s countdown shown | `services/bluetooth/Pairing.qml:147` (31000 on the agent) |
| Code | 48 high line | proposed (`PairingView.qml:13` says 36 bold text) |

### Motion

| What | Value | Source |
|---|---|---|
| Surface reveal | delay 120 ms, in 200, out 110 | proposed, matches the calendar frame |
| Island size | the pill's springs | `pill.spec.json` |
| Wi-Fi join | settles 1.6 s after Connect | proposed (story time) |

## Changes from today's Isla

- Right click menus (proposed). A sidebar item offers Open, Open in Control
  center (when the section has a Control center page), and Reset for the
  sections that hold their own settings (Island, Games, Lock and idle), with
  an undo toast. A tile offers Turn on or off (Next mode for power), Open
  its page, and Open in Settings. Today neither place has a menu, so the
  only way from a tile to its Settings section is through the page.
- The sidebar's title row (Close and "Settings") stays put while the list
  scrolls, so Close is always one click away on a short monitor.
- The page's top fade starts above the first group, so the first caption is
  never half masked.
- A refused Wi-Fi password keeps its message under the field after the
  attempt settles, until the user types again. A transient error was easy
  to miss.
- Location and About gain loading lines and an error line with Retry.
  Today they show nothing while the service answers and nothing when it
  fails.
- An empty Wi-Fi scan says "No networks in range" with Scan again, and an
  empty Bluetooth scan says "Nothing found" with what to try, instead of
  the bare hint a scan that never ran shows.
- About gains Copy all (versions as text, with a toast), for bug reports.
- Clipboard Clear history and Reset carry Undo in their toast.
- The tile chevron is 28 wide instead of 32, so "Power mode" and "Keep
  awake" fit at 13 px without truncation.
- Main padding is 28 instead of 32 at the sides, to keep 640 pages centered
  with room on a 1000 wide app.

## Kit candidates

Everything in `parts/` is shared across this folder and could move to the
kit: `Group` (with `SettingLine`, `GroupNote` and choice rows), `ControlTile`,
`SliderRow`, `Marks` (`Keycap`, `BatteryMark`, `Chip`, `Swatch`, `RowLead`),
`StateLines` (`LoadingLine`, `LoadingRows`, `ErrorLine`, `EmptyGroup`),
`BigButton`, `PageMotion`, `FitDesk` and `glyphs-extra`.

## Unsettled

- The kit's `useContextMenu` ignores the desk's scale, so menus here place
  themselves with their own point math.
- Deeper Control center pages use fixed card heights; Bluetooth with three
  devices leaves spare room.
- The pairing timeout is shown but never fires a decline in the stories.
- The tiles' roving tab stop stays on the first tile after a click.
