// A folder's backup badge (done, running ring, waiting, failed) with its tip on hover.
import QtQuick
import QtQuick.Shapes
import qs.apps.files
import qs.services.state
import qs.ui

// The badge Files.drive.badgeFor gives a folder ({state, glyph, color,
// tip, progress}), or none for null: the glyph in its color, or while it
// runs a ring that fills with the run's progress. Hovering it shows the
// tip ("Title\nBody") on the Desk.
Item {
    id: mark

    required property Item desk
    property var badge: null
    property real size: 14
    readonly property bool running: badge !== null && badge.state === "running"

    visible: badge !== null
    implicitWidth: visible ? size + 2 : 0
    implicitHeight: size + 2

    Glyph {
        anchors.centerIn: parent
        visible: !mark.running
        text: mark.badge ? FileIcons[mark.badge.glyph] || "" : ""
        size: mark.size
        color: mark.badge ? mark.badge.color : Theme.inkFaint
    }

    Shape {
        anchors.centerIn: parent
        width: mark.size
        height: mark.size
        visible: mark.running
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "transparent"
            strokeColor: Qt.alpha(Theme.accent, 0.3)
            strokeWidth: 2

            PathAngleArc {
                centerX: mark.size / 2
                centerY: mark.size / 2
                radiusX: mark.size / 2 - 1
                radiusY: mark.size / 2 - 1
                sweepAngle: 360
            }
        }
        ShapePath {
            fillColor: "transparent"
            strokeColor: Theme.accent
            strokeWidth: 2
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: mark.size / 2
                centerY: mark.size / 2
                radiusX: mark.size / 2 - 1
                radiusY: mark.size / 2 - 1
                startAngle: -90
                sweepAngle: 360 * Math.max(0.02, Math.min(1, mark.badge && mark.badge.progress ? mark.badge.progress : 0))
            }
        }
    }

    // A handler, not a MouseArea: the row's own mouse area sits above it.
    HoverHandler {
        id: hover
    }

    DeskTip {
        desk: mark.desk
        target: mark
        shown: hover.hovered && !!mark.badge && !!mark.badge.tip
        text: mark.badge && mark.badge.tip ? mark.badge.tip : ""
        dx: mark.width + 60
        dy: -12
    }
}
