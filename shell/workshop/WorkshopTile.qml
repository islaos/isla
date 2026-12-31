// One Workshop result: its preview at 16:9 with the title over its foot, a check when it is already subscribed, the selected and hover rings, and the loading bar while the preview is on its way.
import QtQuick
import qs.workshop.thumb
import qs.control.parts
import qs.control.states
import qs.services.state
import qs.ui
import qs.ui.motion
import "../services/i18n/fill.js" as Fill

// Wallhaven's tile (radius 14, 12 bold white over a soft dark fade, a 3
// px `accent` ring when selected, a 2 px `fillHover` ring faded by opacity
// on hover, the face scaled to 0.97 while pressed) with the item's title
// for the resolution, and the `check` glyph on the badges' 42% black disc
// at the top right for an item already in Steam's libraries. The preview
// is isla-system's checked file (at most 2 MiB and 2048x2048), decoded by
// Qt's image loader off the GUI thread at the tile's own pixel size; a
// GIF shows its first frame. Titles are the authors': plain text.
Item {
    id: tile

    property string thumb
    property bool broken: false
    property string title
    property bool subscribed: false
    property bool selected: false
    property bool focused: false

    signal picked
    signal applied

    Accessible.role: Accessible.RadioButton
    Accessible.name: subscribed ? Fill.fill(qsTrId("workshop.workshopTile.subscribed"), [title]) : title
    Accessible.checkable: true
    Accessible.checked: selected
    Accessible.onPressAction: picked()

    Item {
        id: face

        anchors.fill: parent
        scale: mouse.pressed && !Theme.reducedMotion ? 0.97 : 1

        Behavior on scale {
            enabled: !Theme.reducedMotion

            NumberAnimation {
                duration: 120
                easing.type: Easing.OutCubic
            }
        }

        WorkshopThumb {
            anchors.fill: parent
            path: tile.thumb
            title: tile.title
            broken: tile.broken
            subscribed: tile.subscribed
        }

        // Hover: a 2 px ring, faded by opacity.
        Rectangle {
            anchors.fill: parent
            radius: 14
            color: "transparent"
            border.width: 2
            border.color: Theme.fillHover
            opacity: mouse.hot && !tile.selected ? 1 : 0
            visible: opacity > 0.001

            Behavior on opacity {
                enabled: !Theme.reducedMotion

                NumberAnimation {
                    duration: 120
                    easing.type: Easing.OutCubic
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: 14
            color: "transparent"
            border.width: 3
            border.color: Theme.accent
            visible: tile.selected
        }

        Ring {
            shown: tile.focused
            cornerRadius: 14
        }
    }

    MotionArea {
        id: mouse

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.picked()
        onDoubleClicked: tile.applied()
    }
}
