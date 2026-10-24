pragma Singleton

// Apps holding a camera open themselves (V4L2, invisible to PipeWire), from isla-system's inotify watch on the video devices; for the in-use dots and the Control center's "In use" group.
import QtQuick
import Quickshell
import qs.services.core
import qs.services.desktop
import qs.services.privacy.grants
import "apps.js" as Apps

// isla-system's `camera` event (PROTOCOL.md, "Camera") comes at start and
// after every change, so this only listens: nothing polls, in the helper
// or here. Loading later than the helper's start (singletons load on
// first use), it asks for the current list once (`camera`), so a holder
// that began before is not missed. An event is always newer than that
// reply or equal to it, so once any event has arrived the reply is
// dropped; the helper restarting announces its list again. A holder is
// named from its process name through the
// desktop entries ("chrome" is Google Chrome), made safe to show; one of
// Isla's own processes (`own`, QtWebEngine) is the web app given the
// camera, else "Isla". The helper stopping drops them all.
Singleton {
    id: root

    // [{key, app}]: `key` is "pid:<pid>".
    property var holders: []
    // The helper's last list, kept to rename Isla's own holders when a web
    // app is given the camera after they showed.
    property var raw: []
    // A `camera` event arrived: the current-list reply is stale or equal.
    property bool heard: false

    function take(list) {
        raw = list || [];
        holders = raw.map(h => ({
                    key: "pid:" + h.pid,
                    app: h.own ? WebCamera.app : Apps.safe(AppIcons.forClass(String(h.name)).app)
                }));
    }

    Component.onCompleted: IslaSystem.request("camera", {}, (ok, result) => {
        if (ok && !root.heard)
            root.take(result.holders);
    })

    Connections {
        target: IslaSystem

        function onEvent(m) {
            if (m.event !== "camera")
                return;
            root.heard = true;
            root.take(m.holders);
        }

        function onStopped() {
            root.raw = [];
            root.holders = [];
        }
    }

    Connections {
        target: WebCamera

        function onAppChanged() {
            root.take(root.raw);
        }
    }
}
