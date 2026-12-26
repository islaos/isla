# System glance

The CPU, memory, disk, network and temperature numbers in the pill, with a card of graphs.

The numbers come from the `Sampler` service, filled by `isla-system`. Its views sample only while they are on screen, so a new view must hold a `SamplerWatch` too.

- The process behind it: [`packages/isla-system`](../../../packages/isla-system/README.md)
- The graphs: [`packages/isla-native`](../../../packages/isla-native/README.md)

<!-- pages:start -->

## Small folders

- `card/`: The tiles and groups of the System card.
- `graph/`: The one file that imports `Isla.Graph`, loaded on first use so a missing module costs only the graphs.
- `parts/`: The graph loader, its slot and the fixed width live number.
- `widget/`: The System glance's Home widget: the number, three columns, or the meters.

## Files

- `SystemActions.qml`: What the System glance does: open its card on an island (Super+M toggles it) and open btop in the user's terminal.
- `SystemCard.qml`: The System card: the head with uptime and load and Open btop, the CPU, GPU, Memory and Disks tiles, network, temperatures and top processes.
- `SystemGlance.qml`: The System glance: CPU load and temperature in the pill, a bubble and the hub tile, the card with every graph (Super+M), Open btop.
- `SystemIpc.qml`: The `isla-system` IPC handler: Super+M's toggle of the System card on the focused island, and opening or closing it.
- `SystemMini.qml`: The System bubble: the chip glyph, the CPU busy share and a 34 x 14 line of its last samples over the accent at 16%.
- `SystemRow.qml`: The System row in the pill: the CPU glyph, its busy share, a line of its last 16 samples and its smoothed temperature.
- `SystemTile.qml`: The System glance on Home's hub tile: CPU busy share, a 40 x 14 line of its last samples over the accent at 16%, and the temperature, 13 bold.
- `format.js`: The System glance's words and numbers: percentages, temperatures, sizes, network rates, uptime and the card's captions.

<!-- pages:end -->
