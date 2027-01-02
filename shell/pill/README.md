# Pill

The island window, and the state machine that decides what each monitor's pill shows.

`IslaWindow` is one monitor's layer surface. It is a fixed transparent canvas, and the pill changes size inside it. `island/IslandViews.qml` lists every `Activity`. Each view sets its own `priority`, and the wanted one with the highest is on screen. To add a view, add an `Activity` to that list.

At rest the activity is the glance pager, driven by `deck/Deck.qml`: the carousel, the open view, the return to rest, bubbles, temporary glances, menu and edit mode. Keys and IPC reach a deck through `services/island/Decks.qml`.

- The whole picture: [`docs/architecture.md`](../../docs/architecture.md#the-island-pill)
- The glances it pages: [`shell/glances`](../glances/README.md)
- Reference: [`storybook/src/pill`](../../storybook/src/pill/README.md)

<!-- pages:start -->

## Small folders

- `bubbles/`: The glances detached beside the pill, the ears, and the shape that joins them.
- `deck/`: One monitor's state machine.
- `edit/`: Edit mode: reordering the glances and choosing which are in the pill.
- `flight/`: An app's icon flying from where it was opened to the app.
- `glances/`: The resting pill: the glance pager, its dots and its pointer, wheel and key input.
- `island/`: The window's parts: the views, shape, input mask, shadows and keyboard rules.
- `menu/`: The quick actions card under the pill or a bubble.
- `plugins/`: The plugins' own views as activities of the island.

## Files

- `Activity.qml`: One island presentation; the wanted Activity with the highest priority is the one on screen.
- `ActivityStage.qml`: The island body that holds every Activity and picks the one on screen.
- `DeckFocus.qml`: The island's keys: its focus grab (which yields to the switcher and the overview, and ends them when a view starts wanting the keys), and moving the keys to `keys` while a deck layer is up, then back to the item that had them; a card over the scrim closes the layers.
- `IslaWindow.qml`: One island per monitor: the layer window, the morphing body and every Activity in it.
- `IslandAround.qml`: What hangs around the island outside the pill: bubbles, ears and the quick actions card, and their input regions.
- `KeepOpen.qml`: The Keep open button: a drop hung left of an open app that keeps the app on screen while the user works behind it.
- `KeepOpenGrab.qml`: Controller for KeepOpen: the brief keyboard-less reopen of the layer when the focus grab returns over a kept app.
- `PillMotion.qml`: The island body's width, height and radius springs, and when the glance pager drives them directly.

<!-- pages:end -->
