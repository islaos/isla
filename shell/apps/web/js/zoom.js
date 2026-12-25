/* Zoom keys shared by the web apps: Ctrl+= / Ctrl++ / Ctrl+- / Ctrl+0 tell the shell to zoom the view. */

// Like a browser; the shell owns the zoom (it is saved per app and the
// view grows with it, see WebAppView), so it is only told. Uses the app's
// core.js `listen`.
const zoomKey = (event) => {
    if (!event.ctrlKey || event.altKey || event.metaKey) return;
    const step =
        ["=", "+"].includes(event.key) || event.code === "NumpadAdd"
            ? "in"
            : event.key === "-" || event.code === "NumpadSubtract"
              ? "out"
              : event.key === "0" || event.code === "Numpad0"
                ? "reset"
                : "";
    if (step) {
        event.preventDefault();
        event.stopImmediatePropagation();
        console.info(`isla:zoom:${step}`);
    }
};

// Capture on window runs before the app's own handlers.
listen(window, "keydown", zoomKey, true);
