# Themes

Every color Isla draws comes from the active theme: the island, its views,
and the Slack and WhatsApp pages (through the `--isla-*` CSS properties).
Views never use literal colors; they read `Theme.<token>` in QML or
`var(--isla-<token>)` in the injected CSS.

## Appearance

Island settings, "Appearance": Automatic, Light or Dark (state.json
`appearance`: `auto`, `light`, `dark`; IPC `isla appearance <mode>`).
Automatic follows the system: `colors.json`'s `mode`, which Noctalia
rewrites on its light and dark toggle (Super+Shift+T), or, without that
file, the freedesktop portal's `color-scheme` (Noctalia sets the GNOME one,
which the portal reports). "Light theme" and "Dark theme" pick the theme of
each mode (`lightTheme`, `darkTheme`). A switch crossfades every color over
360 ms (140 ms with reduced motion); the web pages restyle at once.

## Built-in themes

|Id|Name|Variant|What|
|---|---|---|---|
|`dark`|Dark|dark|The island and every view on pure black; the ladder above it derived at 1.28:1 per step; ink and accent from the palette. The default dark theme.|
|`light`|Light|light|Everything light, the resting pill included (a soft shadow sets it off the wallpaper): the light-final mock's option B, text darkened to AA.|
|`noctalia`|Noctalia|both|The palette's own roles (`surface`, `surface_container`, `surface_container_high`, `on_surface`, ...), text corrected to AA. When the asked mode is not the palette's (Light forced while Noctalia is dark), brand surfaces stand in and only the accent comes from the palette.|

They live in `shell/services/theme/builtins.js`, written the way a theme
file is.

## Theme files

User themes are JSON files in `~/.config/isla/themes/` (the folder is
created on start; "Open themes folder" in the settings opens it). Isla
watches the folder and each file: a new file shows up in the settings, an
edit applies on save. `docs/themes/example-dusk.json` is an example; copy
it there to try it.

```json
{
  "name": "Dusk",
  "variant": "dark",
  "extends": "dark",
  "tokens": {
    "sheet": "#0b0d14",
    "ink": "#f5f3ef",
    "accent": "#f0a35e",
    "danger": "#ec8a8c"
  }
}
```

|Key|Meaning|
|---|---|
|`name`|Shown in the settings. Default: the file name.|
|`variant`|`"dark"` or `"light"`: the list it shows in. Required unless `extends` gives it.|
|`extends`|A theme id to start from: `dark`, `light`, `noctalia`, or another file as `file:<name>` (its file name without `.json`). The file's tokens override the parent's.|
|`tokens`|Token name to color. Colors: `#rgb`, `#rrggbb`, `#rrggbbaa`, `rgba(r, g, b, a)` (0 to 255, alpha 0 to 1), or `palette:<role>` for a `colors.json` role (`primary`, `surface`, `on_surface`, ...).|
|`contrast`|`"auto"` (default): text and status colors are moved, keeping their hue, until they hold their contrast targets; each move is logged. `"exact"`: kept as given.|
|`ladder`|The least contrast ratio between adjacent surface steps the derivation uses (default 1.28 dark, 1.09 light).|

A theme's id is `file:` plus its file name, so a file never replaces a
built-in. Problems are logged as `isla theme: <file>: ...` lines (the
Quickshell log, `journalctl --user -u quickshell`): invalid JSON drops the
file; an unknown key or token is ignored; a value that is no color falls
back to the derived one; a missing `sheet` or `ink` falls back to the
built-in theme of the variant.

## Tokens

Only `sheet` and `ink` are needed: every other token is derived from the
ones a theme gives (`shell/services/theme/derive.js`), so overriding
`sheet` moves the whole ladder.

|Token|Role|Derived from|
|---|---|---|
|`rest`|The island's body at rest|`sheet`|
|`sheet`|The island's body with a view open, the base every view draws on|given|
|`raised`|Cards, sidebars, inset groups, the composer|`sheet` toward `ink`, one ladder step|
|`raisedHigh`|A card on a card|one step above `raised` (dark: `overlay` when given)|
|`overlay`|Menus, popovers, modals, Quick Look|dark: one step above `raised`; light: `sheet` 65% toward white|
|`hover`|A row under the pointer|`sheet`, one step|
|`selected`|The selected row; text on it moves up one level|the accent tinted into `sheet`, as far as faint text keeps AA on it|
|`input`|Fields|dark `raised`, light `overlay`|
|`ink`, `inkDim`, `inkFaint`|Primary, secondary, tertiary text|`ink` held to 12:1 (dark) or 9:1 (light) on every surface; the others the same hue toward the sheet, held to 7 / 6.2 and 4.6:1|
|`inkDisabled`|Disabled text|3:1 (WCAG exempts disabled controls)|
|`line`|Hairlines between areas|`ink` at 14% (dark), 13% (light)|
|`border`|1 px boundaries of fields and controls|3:1 on `sheet`, `raised`, `input`, `overlay`|
|`fill`, `fillHover`, `fillPress`|Translucent wells and buttons over any surface|`ink` at 12/17/22% (dark), 7/11/15% (light)|
|`accent`, `inkOnAccent`|Accent text, glyphs and fills; ink on an accent fill|`accent` held to 4.5:1 on every surface; black or white|
|`accentTint`, `accentTint2`|Selection tints, badges, remote devices|`accent` at 20/32% (dark), 14/22% (light)|
|`danger`, `dangerTint`, `inkOnDanger`|Errors|held to 4.5:1|
|`success`, `successFill`, `inkOnSuccess`, `successTint`|Success text; the green fill (Join, live)|held to 4.5:1; `#2ec27e`|
|`warning`, `warningTint`|Warnings|held to 4.5:1|
|`attention`, `attentionTint`|Something waits on the user (an agent asking, Coral)|held to 4.5:1; `#fb9769` (dark), `#b8541f` (light)|
|`tip`, `tipInk`|Tooltips and key hints (inverse)|near white (dark), `#1d1f26` (light)|
|`scrim`|Behind modal sheets|black 55% (dark), ink-tinted 28% (light)|
|`shadow`, `restShadow`|The island's shadow open and at rest|black 55% and none (dark); ink-tinted 18% and 16% (light)|
|`knob`|A switch's knob|`ink` (dark), white (light)|
|`bubbleOut`|WhatsApp's outgoing bubble, opaque|`accent` 30% (dark) or 20% (light) into `sheet`|

Text targets on mid-tone ladders (a palette's own surfaces) shrink to what
white or black can reach there, never below AA.

## Where they go

- QML: `Theme.<token>` (`shell/services/state/Theme.qml`), crossfading.
  `Theme.tokens` holds the target values as strings, `Theme.dark` the mode,
  `Theme.mix(a, b, t)` mixes two colors (hovers of solid fills), and
  `Theme.legibleTint(hue, ratio)` moves an identity hue (file kinds,
  calendar marks) toward the ink until it holds `ratio` on every surface.
- Web pages: `shell/apps/web/PagePalette.qml` emits every token as
  `--isla-<kebab-name>` (`--isla-ink-dim`, `--isla-accent-tint-2`) with an
  `--isla-<name>-rgb` twin (`r, g, b`), plus `--isla-scheme` (`light` or
  `dark`) and `color-scheme` on the root.

## Contrast report

`node tools/themes/contrast.mjs [colors.json]` prints, for every built-in
(and any theme file given after the palette), each text role's contrast
on each surface it sits on, and the surface ladder's steps.
