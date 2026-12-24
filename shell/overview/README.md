# Workspace overview

The workspace overview, with windows to drag between workspaces.

`Overview.qml` is the state shared by every monitor, and `OverviewWindow` draws it on each one. Window places are asked from Hyprland only as it opens and when windows change.

Hyprland will not focus a window while an exclusive layer holds the keyboard. Anything that goes to a window or workspace must wait until the overlay lets the keyboard go (`events/OverviewDefer.qml`).

- Testing it: [`docs/sandbox.md`](../../docs/sandbox.md#workspace-overview-and-alerts)

<!-- pages:start -->

## Small folders

- `events/`: What closes or refreshes the overview, and what runs after it closes.
- `grid/`: The workspaces of each monitor, their window tiles and captures, and dragging.

## Files

- `Overview.qml`: The workspace overview's state: open on the focused monitor, the keyboard's cell, going to a workspace or window, moving a window, and every way it closes.
- `OverviewCard.qml`: The overview's card (HANDOFF "Overlay dialog", as the switcher's): the sheet with a hairline ring and a deep shadow, the head over one section per monitor, each a grid of its workspaces.
- `OverviewHead.qml`: The overview's head: the grid glyph in its accent tile, "Workspaces" and how to move a window, and the keys that drive it on the right.
- `OverviewIpc.qml`: The isla-overview IPC target: opens, closes or toggles the workspace overview, and reports its state.
- `OverviewKeys.qml`: The overview's keys while it holds the keyboard: the arrows and Tab move between workspaces, Enter goes, Esc closes; the keyboard leaving closes it.
- `OverviewWindow.qml`: The workspace overview's overlay on one monitor: a layer surface kept mapped and sized to the card, raised over the scrim while the card shows, holding the keyboard while it is up.
- `WindowPlaces.qml`: Where every window sits, read from Hyprland's request socket (j/clients) as the overview opens and when windows open, close or move, and whether that answer has come.
- `overview.js`: The workspace overview's pure parts: the workspaces per monitor, the grid's cell size and places, the arrow keys' walk, and where a window sits in its cell.

<!-- pages:end -->
