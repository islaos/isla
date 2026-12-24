# Search

Find, the search panel of Isla Files, opened by typing anywhere on the Desk.

`SearchModel` holds the state and decides between three modes by the query: empty lists recent files, a leading `/` or `~` completes a path, and anything else searches names, or contents too when "Inside files" is on. Hits arrive in batches from the Rust process; a batch from an older search is ignored.

- The search itself: `src/search/` in [`packages/isla-files`](../../../../packages/isla-files/README.md)

<!-- pages:start -->

## Small folders

- `logic/`: The search requests, the key map and the actions on a hit.
- `parts/`: The text of a result row and an action line of the preview card.

## Files

- `PreviewCard.qml`: Preview of Find's selected hit (v2-2): a large thumbnail, its name and kind, and the actions with their keys.
- `QueryBar.qml`: Find's query row: the search field, then the scope and "Inside files" chips.
- `ResultList.qml`: Find's result list: hits under group headers, or a line saying why there are none.
- `ResultRow.qml`: One row of Find's result list: a group header, or a hit with thumbnail, highlighted name, place and date.
- `SearchHints.qml`: Find's footer: the key hints for moving, Quick Look, Show in folder and typing a path.
- `SearchModel.qml`: Find's state and logic: query, scope, streamed hits, recents, path completion, selection and actions.
- `SearchPanel.qml`: Find in the Desk: recent files, streamed name and content search, and path completion.
- `search-rows.js`: Orders search hits into Find's groups and builds the list rows with their headers.
- `search-text.js`: Pure text helpers for Find: HTML escaping, match highlighting, path expansion and place labels.

<!-- pages:end -->
