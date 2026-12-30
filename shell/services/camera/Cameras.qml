pragma Singleton

// The cameras plugged in, as they come and go; loaded only by the floating camera's window and its settings page.
import QtMultimedia
import QtQuick
import Quickshell
import "camera.js" as Rules

// `list` is [{id, name}], ids as strings (state.json keeps one). In the
// sandbox, which has no video device, ISLA_CAMERA_FAKE (a clip's path,
// with ISLA_DEV=1) stands for two of them.
Singleton {
    id: root

    readonly property string fake: Quickshell.env("ISLA_DEV") === "1" ? Quickshell.env("ISLA_CAMERA_FAKE") ?? "" : "" // i18n: not text
    readonly property var list: fake !== "" ? [
        {
            id: "fake0",
            name: "Test camera" // i18n: not text
        },
        {
            id: "fake1",
            name: "Second test camera" // i18n: not text
        }
    ] : media.videoInputs.map(d => ({
                id: String(d.id),
                name: d.description
            })) // i18n: not text

    // The camera `id` names, or the default one when it is gone or "".
    function device(id) {
        return media.videoInputs.find(d => String(d.id) === id) ?? media.defaultVideoInput;
    }

    // The id in use for the saved `id`.
    function resolved(id) {
        if (list.some(d => d.id === id))
            return id;
        return fake !== "" ? "fake0" : list.length > 0 ? String(media.defaultVideoInput.id) : ""; // i18n: not text
    }

    function format(device, quality) {
        return Rules.format(device.videoFormats, quality);
    }

    MediaDevices {
        id: media
    }
}
