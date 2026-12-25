pragma Singleton

// The floating camera's state: whether it is open, its settings (saved in state.json as one object), and what the camera says when it cannot show.
import QtQuick
import Quickshell
import qs.services.state
import "camera.js" as Rules

// The window (shell/camera) and the Settings app's Camera page both read
// `settings` and change it with set(), so a change on the page shows on
// the open camera at once. It never opens by itself: `open` is not saved,
// so a restart of the island leaves the camera off.
Singleton {
    id: root

    property bool open: false
    readonly property var settings: Rules.settings(IslaState.saved.camera)
    // Why there is no picture, written by the window: "" while it shows or
    // starts, "missing" (no camera), "busy" (another app holds it, or it
    // could not start).
    property string problem: ""
    // The picture is moving.
    property bool live: false

    function show() {
        open = true;
    }

    function hide() {
        open = false;
    }

    function toggle() {
        open = !open;
    }

    // One setting; false when the value does not suit it.
    function set(key, value) {
        const next = Rules.valid(key, value);
        if (next === undefined)
            return false;
        if (JSON.stringify(next) !== JSON.stringify(settings[key]))
            IslaState.setIslandPref("camera", Object.assign({}, settings, {
                [key]: next
            }));
        return true;
    }

    // Several at once, in one write.
    function assign(changes) {
        const next = Object.assign({}, settings);
        for (const key of Object.keys(changes)) {
            const value = Rules.valid(key, changes[key]);
            if (value !== undefined)
                next[key] = value;
        }
        IslaState.setIslandPref("camera", next);
    }

    // The picture as the camera gives it; the frame stays.
    function resetPicture() {
        const d = Rules.defaults();
        assign({
            zoom: d.zoom,
            x: d.x,
            y: d.y,
            brightness: d.brightness,
            contrast: d.contrast,
            saturation: d.saturation
        });
    }

    // Circle, square, 4:3, 16:9, tall, and round again.
    function nextShape() {
        const all = Rules.shapes();
        set("shape", all[(all.indexOf(settings.shape) + 1) % all.length]);
    }
}
