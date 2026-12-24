# Annotate

Drawing over the screen, and the layer the screen capture runs on.

The session lives in `services/annotate/`, shared by every monitor. On the monitor that has one, `AnnotateView` turns the pill into a toolbar and loads `AnnotateOverlay`, the layer where drawing and selecting happen. Capture's bar and countdown, in `shell/capture/`, run on the same session.

- The session: [`services/annotate`](../services/annotate/Annotate.qml)
- Capture's views: [`shell/capture`](../capture/CaptureBar.qml)
- Testing it: [`docs/sandbox.md`](../../docs/sandbox.md#annotate)

<!-- pages:start -->

## Small folders

- `ink/`: The drawing layer itself, the only code that imports `Isla.Ink`, loaded by URL so a missing module costs Annotate alone.
- `toolbar/`: The bars the pill turns into: the drawing tools and Crop.

## Files

- `AnnotateOverlay.qml`: Annotate's layer over one monitor: a full screen surface under the island that takes the pointer and the keyboard, loads the Isla.Ink layer (ink/InkLayer) by URL so a missing module costs Annotate alone, and holds Capture's pick lists.
- `AnnotateView.qml`: Annotate's session on one island: the pill turned into the 52 px bar of its stage (Capture's bar or countdown, the drawing toolbar, Crop's bar) while one runs on this monitor, and the layer over the monitor loaded only then.
- `IslandBlank.qml`: A blank pointer over the whole island window while Annotate copies its monitor, wherever the pointer rests on the island (the pill, an open card), so a software cursor stays out of the copy; it takes no click and no hover otherwise.

<!-- pages:end -->
