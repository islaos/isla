// One output's wallpaper on Hyprland's background layer: the image decoded once at the output's size, a change crossfaded on the GPU.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services.state
import qs.services.wallpaper
import "../apps/files/core/format.js" as Format

// Two image slots: the new image loads (off the GUI thread) into the slot
// that is not shown, then fades in over it with an opacity animation (the
// renderer blends, no script per frame); the old slot then lets its image
// go, so at rest one decoded texture per output stays (about 15 MB at
// 1440p) and nothing runs. Decoded at the output's pixel size and cropped
// to fill it. Namespace `isla-wallpaper`: no blur, no layer animation
// (modules/hyprland.conf).
PanelWindow {
    id: wall

    required property ShellScreen modelData

    readonly property string path: Wallpaper.pathFor(modelData.name)
    // The output's size in device pixels: the window's own ratio, which a
    // fractional scale (1.25) sets, never the screen's whole number.
    readonly property size pixels: Qt.size(Math.round(width * devicePixelRatio), Math.round(height * devicePixelRatio))
    // The window has the output's size: until then (0x0, then a default
    // while it maps) nothing decodes, since an empty size would decode the
    // file at full resolution and every step would decode it again.
    readonly property bool sized: width > 0 && Math.abs(width - modelData.width) < 1 && Math.abs(height - modelData.height) < 1
    // The slot on screen, 0 or 1.
    property int front: 0
    readonly property var slots: [zero, one]

    screen: modelData
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "black"
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "isla-wallpaper"

    // A new path loads into the back slot. Back to the one on screen before
    // the fade ends (Next then Previous): the fade stops and the back slot
    // empties, so the front stays.
    onPathChanged: {
        const back = slots[1 - front];
        fade.stop();
        back.opacity = 0;
        if (slots[front].path === path) {
            back.path = "";
            return;
        }
        back.z = 1;
        slots[front].z = 0;
        back.path = path;
    }

    // The slot behind finished loading its own (still wanted) path: it
    // fades in, then becomes the front.
    function loaded(slot) {
        if (slot === slots[front] || slot.path !== path)
            return;
        fade.target = slot;
        fade.duration = Theme.reducedMotion ? 0 : 600;
        fade.start();
    }

    function settled() {
        const old = slots[front];
        front = 1 - front;
        old.path = "";
    }

    Component.onCompleted: zero.path = path

    Slot {
        id: zero

        sourceSize: wall.pixels
        sized: wall.sized
        onStatusChanged: if (status === Image.Ready)
            wall.loaded(zero)
    }
    Slot {
        id: one

        sourceSize: wall.pixels
        sized: wall.sized
        opacity: 0
        onStatusChanged: if (status === Image.Ready)
            wall.loaded(one)
    }

    NumberAnimation {
        id: fade

        property: "opacity"
        from: 0
        to: 1
        easing.type: Easing.OutCubic
        onFinished: wall.settled()
    }

    // `path` is the file it shows; its URL is encoded (# ? % in names).
    component Slot: Image {
        id: slot

        property string path
        property bool sized: false

        anchors.fill: parent
        source: slot.path !== "" && slot.sized ? Format.fileUrl(slot.path) : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        smooth: true
    }
}
