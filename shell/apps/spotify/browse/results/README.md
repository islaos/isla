# Spotify result list

The result pane of the Spotify browser: one list of typed rows with one highlight.

A small pool of row slots is recycled as the list scrolls. A row must not keep state of its own that carries over to the next item its slot shows.

<!-- pages:start -->

## Small folders

- `kit/`: Parts of the list: placeholder rows, edge fades, the sort button and the drag of queued rows.
- `list/`: The inside of `ResultList`: its slots, highlight, scrolling, page requests and loading or empty states.
- `row/`: The pieces of one row: art, number, text, the right end and its motion.

## Files

- `CardsRow.qml`: A row of 96 px cards (Home: Jump back in, your artists): cover, bold title and a dim line under it.
- `IconButton.qml`: Round glyph button of the browser (row chevrons, remove, hero actions): quiet, or the solid play disc.
- `ListSlot.qml`: One recycled slot of the browser list: shows the row whose index matches it in the pool, at that row's top, drawn by kind.
- `NoteRow.qml`: A note card in the browser list (an API limit explained): a glyph disc, a bold title and one line of text.
- `QueueGrip.qml`: The drag grip over the art of a song Isla queued: veils the art in the sheet's color on hover and drags the row to reorder.
- `ResultList.qml`: Browser result pane: typed rows drawn by a small pool of recycled slots, one springing highlight, springing scroll, the fast-scroll bar and its states.
- `ResultRow.qml`: One browser item row (track, numbered track, episode, album, artist, playlist, show) in all its states.
- `SectionHeader.qml`: A section header row of the browser list: title, a side note or the sort control, and the A to Z loading bar.
- `SkeletonRows.qml`: Loading placeholder: six row-shaped skeletons (art, title and subtitle bars, meta) with a sweeping highlight.

<!-- pages:end -->
