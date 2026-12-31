// The lock's backdrop: the screen's wallpaper blurred 26 px, baked ahead of time into a still picture (isla-lock-bake), darkened by the scrim and faded in; the plain dark ground without a wallpaper.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.state

// HANDOFF "Slice 14": the wallpaper blurred 26 px and darkened (scrim).
// No blur here at all: the island bakes each screen's picture as the
// wallpaper or the monitors change (LockBakes), keyed by the wallpaper's
// path, mtime and size and the screen's size, into
// $XDG_CACHE_HOME/isla/lock-SCREEN-KEY.png. As the lock starts it asks the
// same baker (ISLA_LOCK_BAKE), which answers at once with the current
// picture and bakes only on a miss, off this process; the picture then
// loads asynchronously and the backdrop fades in over 260 ms OutCubic
// (HANDOFF "Motion", scrim). The picture is a quarter of the screen,
// scaled up: a blur leaves nothing finer.
Item {
    id: backdrop

    property string source
    required property string screenName
    property string baked: ""

    opacity: 0
    Component.onCompleted: fadeIn.start()
    onSourceChanged: Qt.callLater(bake)
    onScreenNameChanged: Qt.callLater(bake)
    onWidthChanged: Qt.callLater(bake)
    onHeightChanged: Qt.callLater(bake)

    // One bake at a time; a change during one asks again after it.
    property bool again: false

    function bake() {
        if (baking.running) {
            again = true;
            return;
        }
        const baker = (Quickshell.env("ISLA_LOCK_BAKE") ?? "").trim().split(/\s+/).filter(w => w !== ""); // i18n: not text
        if (source === "" || screenName === "" || baker.length === 0 || width <= 0)
            return;
        baking.command = baker.concat([screenName, source, String(Math.round(width)), String(Math.round(height))]);
        baking.running = true;
    }

    NumberAnimation {
        id: fadeIn

        target: backdrop
        property: "opacity"
        to: 1
        duration: 260
        easing.type: Easing.OutCubic
    }

    Image {
        anchors.fill: parent
        source: backdrop.baked === "" ? "" : "file://" + backdrop.baked
        sourceSize.width: Math.ceil(backdrop.width / 4)
        sourceSize.height: Math.ceil(backdrop.height / 4)
        asynchronous: true
        cache: false
        smooth: true
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.scrim
    }

    Process {
        id: baking

        stdout: StdioCollector {
            onStreamFinished: backdrop.baked = text.trim()
        }
        onExited: code => {
            if (code !== 0)
                console.warn("isla-lock: no backdrop for", backdrop.screenName); // i18n: not text
            if (backdrop.again) {
                backdrop.again = false;
                backdrop.bake();
            }
        }
    }
}
