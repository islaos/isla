pragma ComponentBehavior: Bound

// The apps widget's S form: the first four apps' glyphs over its name.
import QtQuick
import qs.glances.parts
import qs.services.state
import qs.ui

Item {
    id: marks

    property var apps: []

    Grid {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 8
        columns: 2
        spacing: 4

        Repeater {
            model: marks.apps

            delegate: Glyph {
                required property var modelData

                width: 18
                height: 16
                horizontalAlignment: Text.AlignHCenter
                size: 15
                text: modelData.glyph
            }
        }
    }

    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 45
        size: 11
        color: Theme.inkDim
        text: qsTrId("panel.appMarks.apps")
    }
}
