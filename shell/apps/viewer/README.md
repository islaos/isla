# Isla Viewer

The viewer for pictures and videos, with paging through the file's folder.

`Viewer.qml` is the singleton, with its state and actions in `core/`. `ViewerView.qml` is the island's activity, which builds `ViewerFrame.qml` only while open. The folder listing and Move to Trash go through Isla Files' core.

The shell never decodes an original file. The sandboxed player does it, through `Isla.Viewer`, and the thumbnails come from the `isla-files` sandbox; keep it so for anything that shows or exports a file.

- The player: [`packages/isla-wallpaper-player`](../../../packages/isla-wallpaper-player/README.md)
- The QML module: [`packages/isla-native/viewer`](../../../packages/isla-native/viewer/README.md)
- Running it: [`docs/sandbox.md`](../../../docs/sandbox.md#isla-viewer)

<!-- pages:start -->

## Small folders

- `core/`: The state and the actions: folder, paging, Copy, Edit in Annotate, Trash and Undo.
- `frame/`: The head's slot, the folder strip's layer and intent, and the springs of the frame.
- `head/`: The head: the file's name and position, the zoom controls and the actions.
- `help/`: The keyboard help card.
- `info/`: The Info panel beside the picture or video.
- `keys/`: The keys that are only for pictures or only for videos.
- `native/`: The only files that import `Isla.Viewer`, loaded by URL through `ViewerKit`, so a missing module costs the viewer alone.
- `parts/`: The viewer's own buttons, tooltips, key caps and corner rounding.
- `strip/`: The strip of thumbnails of the folder.
- `toast/`: The toast at the foot: Undo, "Copied", errors and the zoom hint.
- `transport/`: The video controls: play, seek bar, volume, Loop and speed.
- `well/`: The area that shows the picture or video, with its minimap, side buttons and error message.

## Files

- `Viewer.qml`: Isla Viewer's state: the monitor it is open on, the file shown among its folder's pictures and videos, paging, and its actions (Copy, Edit in Annotate, Show in Isla Files, Move to Trash with Undo) with their toast.
- `ViewerFrame.qml`: Isla Viewer's frame inside the island: the head, the media well with the transport or the folder strip under it and Info beside it, the tooltips, the keyboard help and the keys.
- `ViewerIpc.qml`: The `isla-viewer` IPC handler: open a picture or a video in Isla Viewer on the focused monitor (isla-open viewer, the desktop entry), close it, page it and its status.
- `ViewerKeys.qml`: Isla Viewer's keys (the mock's table): paging, zoom and pan for pictures, play, seek, volume, Loop and speed for videos, the actions, and Esc closing what is open first.
- `ViewerView.qml`: Isla Viewer in the island: the Activity the pill grows into, the monitor less room for a notification's ear on the left and right and 48 at the bottom, flush with the top, radius 34, holding the frame only while open.
- `media-words.js`: Isla Viewer's error words: the title and line for a native item's error, and the toast for a failed Copy or Edit export.
- `media.js`: Isla Viewer's file facts: which files it opens (by type or name), their kind and type label, times as clock text, and the words for each error its native items and its exports report.

<!-- pages:end -->
