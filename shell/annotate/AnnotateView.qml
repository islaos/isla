pragma ComponentBehavior: Bound

// Annotate on one island: the pill turned into the 52 px toolbar while a session runs on this monitor, and the drawing layer over the monitor loaded only then.
import QtQuick
import Quickshell
import qs.annotate.toolbar
import qs.pill
import qs.services.annotate
import qs.services.state
import qs.ui

// HANDOFF "Beyond Noctalia", Annotate: 52 high, radius 26, over anything
// open (104, under the session countdown and the pairing card); the
// deck stays as it was underneath and comes back after (`covers`). The
// toolbar takes no keyboard: the drawing layer holds it (Esc, Ctrl+Z,
// Ctrl+C). Without Isla.Ink the island says Annotate is unavailable for a
// moment instead.
Activity {
    id: view

    required property string screenName
    readonly property bool here: Annotate.screen === screenName
    readonly property bool unavailable: here && Annotate.phase === "unavailable"
    // While the screen is being copied the pointer is blank over the
    // whole island window, the toolbar not yet on screen included (the
    // first copy comes before it shows), and the island, though
    // invisible, takes no click. The window holds that IslandBlank
    // itself (IslaWindow): a `parent` bound to QsWindow.contentItem
    // changes while Qt hands the window down the tree, which leaves the
    // MouseArea a window reference too many, freed with the window and
    // read again when the monitor goes.
    readonly property bool blanking: here && Annotate.islandHidden

    name: "annotate"
    priority: 104
    covers: true
    radius: 26
    wanted: here && (Annotate.toolbar || unavailable)
    implicitWidth: unavailable ? note.implicitWidth + 40 : toolbar.implicitWidth
    implicitHeight: 52

    // The whole island goes for the frames Annotate copies this monitor
    // in, so the copy never has it.
    Binding {
        target: view.QsWindow.contentItem
        property: "opacity"
        value: 0
        when: view.blanking
        restoreMode: Binding.RestoreBindingOrValue
    }

    Reveal {
        anchors.fill: parent
        shown: view.shown && !view.unavailable
        delay: 60
        fromScale: 0.96

        AnnotateToolbar {
            id: toolbar

            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // On the island body, over every activity, not in this one: the first
    // copy runs while this view is still hidden, and so disabled, and a
    // click there would reach the pager.
    MouseArea {
        parent: view.parent
        anchors.fill: parent
        z: 1
        visible: view.blanking
        acceptedButtons: Qt.AllButtons
    }

    Reveal {
        anchors.fill: parent
        shown: view.shown && view.unavailable
        delay: 60
        fromScale: 0.96

        Row {
            id: note

            anchors.centerIn: parent
            spacing: 8

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                size: 18
                color: Theme.danger
                text: Theme.glyph.alert
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Annotate is unavailable"
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }
        }
    }

    // Nothing of the layer exists while no session runs here.
    LazyLoader {
        active: view.here && Annotate.phase !== "unavailable"

        AnnotateOverlay {
            island: view
        }
    }
}
