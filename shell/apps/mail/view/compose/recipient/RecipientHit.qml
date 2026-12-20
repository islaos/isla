pragma ComponentBehavior: Bound

// One address suggestion under a recipients line: the person's picture and name, lit under the pointer or the keyboard's pick.
import QtQuick
import qs.apps.mail.view.kit
import qs.services.state
import qs.ui
import qs.ui.motion
import "../../mail-format.js" as F

// The delegate of RecipientField's suggestions.
Rectangle {
    id: hit

    required property var modelData
    required property int index
    // Whether the keyboard's pick is on this row.
    property bool picked: false

    // The row was clicked.
    signal chosen

    height: 34
    radius: 10
    color: hit.picked || hitMouse.hot ? Theme.fillHover : Qt.alpha(Theme.fillHover, 0)

    Avatar {
        x: 6
        anchors.verticalCenter: parent.verticalCenter
        size: 22
        person: hit.modelData
    }
    Text {
        x: 36
        width: parent.width - 44
        anchors.verticalCenter: parent.verticalCenter
        text: F.full(hit.modelData)
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(12.5)
        color: Theme.ink
        renderType: Theme.textRendering
    }
    MotionArea {
        id: hitMouse

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: hit.chosen()
    }
}
