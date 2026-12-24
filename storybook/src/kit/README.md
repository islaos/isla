# Kit

The kit is the set of base components every Isla screen in this Storybook is built from. Each one ports a QML part of the shell where one exists, and proposes one where the shell has none yet. Everything is React 19 with inline styles on the `--isla-*` tokens, fonts come from `useIslaTheme().fonts`, and every hover, press, fade and spring is replayed from story time (`useTrack`, `useTween`, `useSpring`), so a frozen `islaTime` always shows the same frame. Stories live under `Kit/<Component>`.

Import from the barrel:

```js
import { Button, CircleButton, Row, TextField, ContextMenu, Toast, glyphs } from '../kit';
```

or from a component's own file (`src/kit/buttons/Button.jsx`) when a story wants only one.

## Index

| Component | Path | API in one line |
|---|---|---|
| Button | buttons/Button.jsx | `<Button variant="primary\|secondary\|quiet\|destructive" size="md\|sm" glyph trailing disabled forced onPress>` |
| CircleButton | buttons/CircleButton.jsx | `<CircleButton glyph label size=40 variant="default\|quiet\|solid\|on\|toggled\|dim" level badge disabled forced onPress>` |
| SegmentedControl | controls/SegmentedControl.jsx | `<SegmentedControl options={[{value,label,glyph}]} value onChange label>` |
| Slider | controls/Slider.jsx | `<Slider value={0..1} onChange label width=240>`; arrows step 5% |
| Tabs | controls/Tabs.jsx | `<Tabs items value onChange orientation="vertical\|horizontal" label>` |
| Toggle | controls/Toggle.jsx | `<Toggle checked onChange label>` |
| TextField, SearchField | fields/TextField.jsx | `<TextField value onChange placeholder label glyph size="md\|lg" clearable trailing error onKeyDown autoFocus forced>` |
| Row | rows/Row.jsx | `<Row title detail glyph leading trailing hint selected marked danger density="list\|setting\|compact" onPress {...rest}>` |
| ContextMenu, useContextMenu | menu/ContextMenu.jsx | `<ContextMenu open x y bounds items label onTrigger onClose>`; items `{id,label,glyph,shortcut,items,separator,header,danger,disabled}` |
| MenuPanel | menu/MenuPanel.jsx | one panel of the menu: `<MenuPanel items lit idBase label onLight onTrigger>` |
| menu-model, menu-keys | menu/menu-model.js, menu/menu-keys.js | pure `place`, `placeSub`, `step`, `typeahead` and the `menuKey(model, key, items)` reducer |
| Toast, useToast | feedback/Toast.jsx | `<Toast shown text glyph tone="neutral\|success\|danger" action={{label,onPress}} appear>` |
| Tooltip, HoverTip, useHoverTip | feedback/Tooltip.jsx | `const tip = useHoverTip(); <HoverTip tip={tip.tip} shown={tip.shown}>`; `tip.bind(id, title, hint)` on each target |
| EmptyState, Note | feedback/EmptyState.jsx | `<EmptyState glyph title body action tone compact>`; `<Note>` for a one-line list empty |
| Spinner, LoadingBar, RowPlaceholder | feedback/Spinner.jsx | `<Spinner size label>`, `<LoadingBar width label>`, `<RowPlaceholder lead lines height>` |
| AppIcon | identity/AppIcon.jsx | `<AppIcon app={{name,glyph,tone}} size=32 variant="tile\|mono" running badge label>` |
| Avatar | identity/Avatar.jsx | `<Avatar name size=36 shape="circle\|square" glyph presence="online\|away\|busy\|offline" ring>` |
| Badge | identity/Badge.jsx | `<Badge count tone="accent\|danger\|neutral" dot ring label>`; bumps when the count rises |
| Surface, Sheet, SectionHead | surface/Surface.jsx | `<Surface level="sheet\|raised\|tile\|raisedHigh\|overlay\|input" radius padding shadow border>` |
| Scrim | surface/Scrim.jsx | `<Scrim shown onPress label>{card}</Scrim>`; Escape and a click outside dismiss |
| usePress, usePressable, mergeHandlers | core/use-press.js | `const { handlers, look } = usePressable({ disabled, forced }, 'circle\|capsule\|tile\|row')` |
| StateFills, FocusRing | core/Layers.jsx | the hover and press fills and the 2 px focus ring drawn inside a pressable |
| useTrack, useTween, useSpring, motion, curves | core/use-track.js | story-time tracks of a value; `useSpring(value, motion.slide)` |
| glyphs | core/glyphs.js | Nerd Font codepoints by Glyphs.qml's names |

`Specimen.jsx` (Stage, Group, Cell, OnSheet, Hint) only lays out the gallery stories and is not part of the barrel. `identity/fixtures.js` holds the fictional people and apps the stories share.

## Spec

Every value is in the component's exported spec object, so a story, a test or a diff reads the same number. "Proposed" means the shell has no such part (or no such value) yet, so the kit picked one.

### Scroll bars

Every scroll area uses one style, `theme/scrollbar.css`, imported by `.storybook/preview.jsx`; never set `scrollbarWidth` or `::-webkit-scrollbar` on a component. It ports the shell's ScrollRail: a 6 px pill thumb in `inkFaint` (`inkDim` under the pointer or while dragged), a `fill` track that shows only while the pointer is on the scroller, no arrows, and a faint thumb at rest so the position stays readable. The bar is 10 px wide, inset from the ends so it clears the island's corners. A scrolling page keeps its laid-out width: give its scroller `padding-right: padX - 10` plus `scrollbar-gutter: stable` (see `ControlCard`), and never rely on `overflow-x`. A strip that fades at its edge opts out with `data-scrollbar="none"` (the chat folder tabs).

### Press, hover and focus (core)

| Value | Kit | Source |
|---|---|---|
| circle press scale | 0.92 | shell/ui/CircleButton.qml:91 |
| capsule, tile, row press scale | 0.96, 0.97, 0.985 | proposed (scaled to the control's size so a big row does not lurch) |
| press motion | spring 0.2 / 0.62, retargets mid press | proposed, replaces CircleButton.qml:98-100 (160 ms tween) |
| hover fill fade | 140 ms OutCubic, opacity only | shell/ui/motion/HoverFill.qml:16, 28 |
| circle hover fade | 120 ms | shell/ui/CircleButton.qml:147-151 |
| focus ring | 2 px accent, 3 px outside, radius + 3 | shell/panel/hub/HubRing.qml:15-19 |
| focus ring shows on keyboard focus only | `:focus-visible` | shell/panel/hub/HubRing.qml:6 |
| slide spring (thumbs, lens, highlight) | 0.36 / 0.8 | storybook pill Deck spring, shell/pill/deck/Deck.qml:70 |
| overlay grow | 0.3 / 0.86 from 0.96 | shell/ui/motion/OverlayMotion.qml:26-42 (approximated) |
| reduced motion | springs and tweens snap | shell/ui/motion/OverlayMotion.qml:18-19 |

### Buttons

| Value | Kit | Source |
|---|---|---|
| Button md | h 36, pad 0 16, radius 18, 13 bold, gap 8, glyph 16 | shell/control/parts/PillButton.qml:7, 38 |
| Button sm | h 32, pad 0 12, 12 bold | proposed |
| solid face hover | mix 14% toward ink | shell/control/parts/PillButton.qml:43 |
| CircleButton | 40 round, glyph 16 | shell/ui/CircleButton.qml:89, 114 |
| disabled | opacity 0.34 | shell/ui/CircleButton.qml:47 |
| level ring | 2.5 px accent arc from 12 o'clock, spring 0.32 / 0.86 | shell/ui/CircleButton.qml:157-158 |
| faces default, quiet, solid, on, dim | fill, none, ink, accent, fillPress | shell/ui/CircleButton.qml:7-15 |
| toggled face (accent glyph plus a dot) | | proposed |

### Controls

| Value | Kit | Source |
|---|---|---|
| Segmented track | h 36, pad 4, radius 18, `fill` | shell/settings/Segmented.qml:10, 42 |
| Segmented item | h 28, pad 0 12, radius 14, 12 px, gap 8 | shell/settings/Segmented.qml:75-76, 87, 106, 121 |
| Segmented thumb | slides on the slide spring | proposed (the shell cross-fades) |
| Slider | track 6 r 3, thumb 16, inset 8 | shell/control/parts/Slider.qml:35-38, 51-53 |
| Slider step | 5% per arrow or wheel notch | shell/control/parts/Slider.qml:8, 20-21 |
| Slider grab | thumb grows to 1.25 while dragged | proposed |
| Toggle | 36 x 22, radius 11, knob 16 at x 3 or 17, 200 ms | shell/settings/Toggle.qml:25, 46-61 |
| Toggle press stretch | knob widens 4 px while held | proposed |
| Tabs vertical | h 36, radius 12, pad 0 10, 13 px | proposed (the sidebars of shell/apps differ per app) |
| Tabs horizontal | h 32, radius 16, pad 0 14 | proposed |

### Fields and rows

| Value | Kit | Source |
|---|---|---|
| TextField lg | h 48, radius 20, pad 0 8 0 16, gap 12, text 15 | shell/launcher/LauncherField.qml:9, 28, 48 |
| placeholder | 13 px `inkFaint` | shell/launcher/LauncherField.qml:70 |
| TextField md | h 36, radius 18, text 13 | proposed |
| focus ring on a field | shown on any focus | proposed (the launcher field has none) |
| Row list | min h 52, lead 28 at x 10, text at x 48, 14 bold over 12 | shell/launcher/apps/AppRow.qml:39, 66, 77, 89 |
| Row marked dot | 4 px accent at x 2 | shell/launcher/apps/AppRow.qml:25-29 |
| Row hint | the selected row's trailing action, 140 ms fade | shell/launcher/apps/AppRow.qml:96-98 |
| Row setting, compact | min h 48 and 40 | proposed |

### Menu

| Value | Kit | Source |
|---|---|---|
| panel | w 236, pad 6, radius 14, 1 px `line` | shell/ui/MenuPanel.qml:64-70 |
| row | h 32, radius 9, glyph box 20, text 13, shortcut 11 | shell/ui/MenuPanel.qml:123-153 |
| placement | clamped 8 px from the edges, flips up near the bottom | shell/ui/ContextMenu.qml:33 |
| submenu | beside the row, overlap 4, flips left | shell/ui/ContextMenu.qml:57-58 |
| open, close | 120 ms in, 80 ms out, from 0.96 | shell/ui/ContextMenu.qml:131 |
| keyboard | arrows, Home, End, Right and Left through a submenu, typeahead | proposed (the shell menu is pointer only) |

### Feedback

| Value | Kit | Source |
|---|---|---|
| Toast | h 36, radius 18, 13 px, rises 8 px in 200 ms, fades 180 ms | shell/control/parts/CardToast.qml:1, 25-51, 63 |
| Toast dwell | 2.6 s | shell/control/parts/CardToast.qml:72 |
| Toast with an action | dwells 5.6 s | proposed (time to reach Undo) |
| Tooltip | h 26, radius 13, 12 over 11, gap 7, 6 px above, from 0.94 | shell/panel/hub/DockTip.qml:15-65 |
| Tooltip timing | 300 ms on a fresh hover, 160 ms slide between neighbours, 120 ms fade | shell/panel/hub/HoverTip.qml:7, 44; DockTip.qml:29-35 |
| LoadingBar | h 4, radius 2, a 34% accent segment | shell/control/states/LoadingBar.qml:5, 17-34 |
| Spinner, RowPlaceholder | 0.75 arc, 0.9 s turn | proposed |
| EmptyState | disc 48, title 15, body 13, max width 260, one action | proposed |

### Identity and surfaces

| Value | Kit | Source |
|---|---|---|
| Badge | h 21, min pad 12, 11 px, "99+" past 99 | shell/panel/hub/AppGrid.qml:163-174 |
| Badge ring | 2 px of the surface under it | shell/panel/hub/AppGrid.qml:156 |
| Badge bump | to 1.22 over 320 ms when the count rises | proposed |
| AppIcon tile | radius 0.28 of the size, glyph 0.56 | proposed (the launcher's tinted tiles) |
| AppIcon mono | glyph 0.62 in ink | shell/panel/hub/AppGrid.qml:73 |
| Avatar | initials on one of five tints picked from the name | proposed |
| surfaces | sheet, raised, raisedHigh, overlay as tokens | shell/services/state/Theme.qml:35-41 |
| sheet radius 34, raised 22, overlay 14 | | proposed radii, overlay from shell/ui/MenuPanel.qml:66 |

## Changes from today's Isla

- **Press is a spring, not a tween.** CircleButton scales with a 160 ms OutBack tween; the kit uses one underdamped spring (0.2 / 0.62) for every pressable, scaled per kind. A spring retargets when a press is released halfway, so fast clicks never snap, and one curve makes buttons, tiles and rows feel like one system.
- **One press scale per kind.** A 0.92 press on a 600 px row would lurch; rows press to 0.985 and tiles to 0.97, so the travel in pixels stays similar.
- **Focus rings everywhere, keyboard only.** The shell draws HubRing only in the hub. The kit draws it on every control, and only on `:focus-visible`, so pointer clicks stay clean while keyboard users always see where they are.
- **The context menu has a keyboard.** Arrows, Home, End, typeahead and submenus by Right and Left, as a pure reducer (`menu-keys.js`) that tests can drive.
- **Toasts can carry one action.** An action toast dwells 5.6 s instead of 2.6 s, so Undo is reachable.
- **Segmented thumbs slide.** The chosen segment's background moves on the slide spring instead of cross-fading, which shows where the choice went.
- **Fields show a focus ring.** The launcher field relies on the caret alone; a ring makes the focused field obvious in a dense settings page.
- **Empty states always offer the fix.** EmptyState takes one action, so an empty list says what to do next, not only that it is empty.
- **Every shell path is cited.** Each kit file's first line names the QML it ports, so a change on either side is easy to find.
