pragma ComponentBehavior: Bound

// The Settings app's sidebar: Close and "Settings", then the sections under their group labels (System, Look, Session, Isla).
import QtQuick
import qs.control.parts
import qs.services.guide
import qs.services.state
import qs.ui.scroll

// The mock's Sidebar.jsx: 240 wide (the app sets it), padding 8, radius 16,
// `raised`; the title row is "Settings" 15 bold (the app is hosted in the
// island, so Esc closes it and there is no Close button); group labels 11
// bold `inkFaint` on a 28 line, items 32 high 2 apart, the selection a
// `selected` pill that slides 240 ms between them. The list scrolls under
// a 28 px fade at its foot. Keyboard (the app's HubKeys, section "side"):
// `focusIndex` is the section's index in order.
Rectangle {
    id: side

    // [{ title, items: [{ id, title, glyph }] }] (sections.js).
    property var groups: []
    property string current
    property int focusIndex: -1

    readonly property var flat: groups.reduce((all, g) => all.concat(g.items), [])
    // The current item's top inside the list (group lines are 28, items 34), -1 when none.
    readonly property real selectionY: {
        let y = 0;
        for (const g of groups) {
            y += 28;
            for (const it of g.items) {
                if (it.id === current)
                    return y;
                y += 34;
            }
        }
        return -1;
    }

    signal picked(string id)
    // A section's right click: its id, the item and the pointer in it.
    signal menuRequested(string id, Item item, real x, real y)

    radius: 16
    color: Theme.raised

    // The title row stays put while the sections scroll under it, so Close
    // is always one click away on a short monitor.
    Item {
        id: titleRow

        x: 8
        y: 16
        width: parent.width - 16
        height: 40

        Text {
            x: 6
            anchors.verticalCenter: parent.verticalCenter
            text: "Settings"
            font.family: Theme.font
            font.pixelSize: Theme.fs(15)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
    }

    Flickable {
        x: 8
        y: 48
        width: parent.width - 16
        height: parent.height - 56
        contentWidth: width
        contentHeight: column.implicitHeight + 5
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height
        clip: true

        // The selection: one pill under the current item that slides
        // between them (240 ms, out-cubic) instead of each fill fading.
        Rectangle {
            y: 5 + side.selectionY
            width: parent.width
            height: 32
            radius: 8
            color: Theme.selected
            visible: side.selectionY >= 0

            Behavior on y {
                enabled: !Theme.reducedMotion

                NumberAnimation {
                    duration: 240
                    easing.type: Easing.OutCubic
                }
            }
        }

        Column {
            id: column

            y: 5
            width: parent.width

            Repeater {
                model: side.groups

                delegate: SideGroup {
                    required property var modelData

                    width: column.width
                    model: modelData
                    current: side.current
                    focusIndex: side.focusIndex
                    flat: side.flat
                    onPicked: id => side.picked(id)
                    onMenuRequested: (id, item, x, y) => side.menuRequested(id, item, x, y)
                }
            }
        }

        EdgeScroll {}
    }

    // The foot fades into the sidebar's face (the mock masks the list).
    Rectangle {
        x: 0
        y: parent.height - 28
        width: parent.width
        height: 28
        radius: side.radius
        gradient: Gradient {
            GradientStop {
                position: 0
                color: "transparent"
            }
            GradientStop {
                position: 1
                color: Theme.raised
            }
        }
    }
}
