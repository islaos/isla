// The right end of the Features map's foot: the selected feature's keycaps or hint, then "Enter opens, Esc closes".
import QtQuick
import qs.services.guide
import qs.services.state
import qs.switcher
import qs.ui
import "../services/guide/features.js" as Registry

Row {
    id: keys

    property var entry: null
    property var caps: []

    component Hint: Text {
        anchors.verticalCenter: parent.verticalCenter
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    spacing: 4

    Repeater {
        model: keys.caps

        delegate: Keycap {
            required property string modelData

            anchors.verticalCenter: parent.verticalCenter
            key: modelData
        }
    }
    Hint {
        visible: keys.caps.length === 0 && (keys.entry?.hint ?? "") !== ""
        text: Registry.text(keys.entry?.hint)
    }
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        visible: keys.caps.length > 0 || (keys.entry?.hint ?? "") !== ""
        width: 13
        height: 24
        color: "transparent"

        Rectangle {
            anchors.centerIn: parent
            width: 1
            height: 24
            color: Theme.line
        }
    }
    Keycap {
        anchors.verticalCenter: parent.verticalCenter
        visible: keys.entry !== null && keys.entry.opens !== false
        key: "Enter" // i18n: not text
    }
    Hint {
        visible: keys.entry !== null && keys.entry.opens !== false
        text: qsTrId("guide.guideFootKeys.opens")
        rightPadding: 8
    }
    Keycap {
        anchors.verticalCenter: parent.verticalCenter
        key: "Esc" // i18n: not text
    }
    Hint {
        text: qsTrId("guide.guideFootKeys.closes")
    }
}
