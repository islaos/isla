# Spotify browser

The search field, the tabs and the one list of pages the Spotify app browses and drills into.

`Browser.qml` is the entry. `control/` holds selection and navigation, `nav/` keeps the page stack and fills it through `Spotify.load` and `Spotify.loadAt`, and `results/` draws the rows. The rows themselves are built in [`service/`](../service/README.md).

<!-- pages:start -->

## Modules

- [`results/`](results/README.md): The result pane of the Spotify browser: one list of typed rows with one highlight.

## Small folders

- `bar/`: The search field and the chips under it: tabs, type filters and the queue hint.
- `control/`: The browser's navigation, selection, sort button and saved place.
- `nav/`: The page stack and its rules: paging under placeholders, the cache and what a library write makes stale.
- `place/`: The place in the browser as plain data, to save it and go back to it.

## Files

- `BrowseChrome.qml`: What the browser shows: the search field, the bar (tabs, type filters or the drill header) and the result list, each revealed in turn.
- `Browser.qml`: Spotify browser: the search field, the tabs or type filters, and one list of pages with drill-ins, which it can save and put back.
- `DrillHeader.qml`: Header inside an album, artist, playlist or show page: a back button, the title and the kind.
- `DrillHero.qml`: The top of a drilled-in page (album, playlist, artist, show, liked songs): cover 96, kind, title, facts, actions.
- `HeroFacts.qml`: The kind, title and facts lines of a drilled-in page's hero.
- `browse-keys.js`: The browser's own keys, ahead of the view's key model: queue reorder and remove, filter cycling, Home and End, the sort, open and back.
- `row-actions.js`: What the browser's rows do: Enter plays or opens a row, a Home card opens or plays, Shift Enter queues, and Isla's queued rows move.
- `selection.js`: Row rules for the browser list: which rows select, their heights and tops, and keyboard stepping.

<!-- pages:end -->
