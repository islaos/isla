// The scrim behind a card or overlay outside the island (the pairing card, the window switcher, the workspace overview): its monitor dims, and a click on it reaches no window behind.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services.island
import qs.services.state
import qs.ui.wave

// HANDOFF "Motion", Scrim: opacity over 260 ms OutCubic, the same under
// reduced motion, stepped by the scrim's own frames (WaveTween). A layer
// surface of its own under the island (namespace isla-scrim, ordered
// below it by modules/hyprland.conf), one per monitor; it is mapped only
// while a ScrimHold (Scrims) is on for its monitor or the shade still
// fades, so it costs nothing otherwise. Each show maps it afresh, never
// raising a kept surface from the background layer: Hyprland (0.56)
// sets a layer above a fullscreen window only as it maps, so a raised
// top layer would neither dim nor catch clicks over a fullscreen app,
// and a click outside the polkit dialog must never reach the window
// behind. Hyprland also drops "above fullscreen" from every layer of a
// monitor whose fullscreen state or shown workspace changes (its
// fullscreen, workspacev2 and activespecial events), so while it shows,
// such an event on its monitor maps it afresh once more. That remap can
// end the polkit dialog's focus grab, which cancels the request: the
// safe way to fail, as nothing is authorized. While held it takes the
// pointer, and a click goes to the newest hold when that hold catches
// clicks. As the last hold goes the input region empties at once, so the
// fade out never eats a click.
PanelWindow {
    id: scrim

    required property ShellScreen modelData
    // Kept while a removed monitor's scrim is torn down (modelData null).
    readonly property string screenName: modelData ? modelData.name : screenName
    readonly property ScrimHold hold: modelData ? Scrims.on(screenName) : null
    readonly property bool wanted: hold !== null
    readonly property bool shown: wanted || shade.opacity > 0.001
    // Unmapped for one turn so the next map is a fresh one (remap).
    property bool remapping: false

    function remap() {
        if (!shown || remapping)
            return;
        remapping = true;
        Qt.callLater(() => scrim.remapping = false);
    }

    screen: modelData
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: shown && !remapping
    mask: Region {
        item: scrim.wanted ? shade : null
    }

    WlrLayershell.namespace: "isla-scrim"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // `fullscreen` names no monitor, and Hyprland clears "above
    // fullscreen" on the monitor of the window that changed, which may
    // not be the focused one: every showing scrim remaps at once (a spare
    // remap is harmless). `activespecial` names its monitor: remap at
    // once there. `workspacev2` names a workspace, whose monitor
    // Quickshell knows only after its refresh: those wait until `settle`
    // ends, a deadline from the first one, never pushed back by a burst.
    property var pendingWorkspaces: []

    Connections {
        target: Hyprland
        enabled: scrim.shown

        function onRawEvent(event) {
            if (event.name === "fullscreen") {
                scrim.remap();
            } else if (event.name === "activespecial") {
                if (event.parse(2)[1] === scrim.screenName)
                    scrim.remap();
            } else if (event.name === "workspacev2") {
                scrim.pendingWorkspaces = scrim.pendingWorkspaces.concat([event.parse(2)[0]]);
                if (!settle.running)
                    settle.start();
            }
        }
    }

    Timer {
        id: settle

        interval: 50
        onTriggered: {
            const ids = scrim.pendingWorkspaces;
            scrim.pendingWorkspaces = [];
            const hit = Hyprland.workspaces.values.some(w => ids.includes(String(w.id)) && w.monitor && w.monitor.name === scrim.screenName);
            if (hit)
                scrim.remap();
        }
    }

    Rectangle {
        id: shade

        anchors.fill: parent
        color: Theme.scrim

        WaveTween {
            target: shade
            prop: "opacity"
            to: scrim.wanted ? 1 : 0
            duration: 260
            easing: Easing.OutCubic
        }

        MouseArea {
            anchors.fill: parent
            enabled: scrim.wanted && scrim.hold.catches && !Scrims.grabbed
            onClicked: {
                const h = scrim.hold;
                if (h !== null && h.catches)
                    h.clicked();
            }
        }
    }
}
