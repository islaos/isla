// The live status pill of the detail's when line: "in 12 min" in accent, "now · ends in 20 min" in green, "ended" faint.
import QtQuick
import qs.services.state

Rectangle {
    id: pill

    property string text
    // "soon" | "now" | "off"
    property string kind

    visible: text !== ""
    implicitWidth: label.implicitWidth + (kind === "off" ? 0 : 16)
    implicitHeight: 20
    radius: 10
    color: kind === "soon" ? Theme.accentTint : kind === "now" ? Theme.successTint : "transparent"

    Text {
        id: label

        anchors.centerIn: parent
        text: pill.text
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.weight: pill.kind === "off" ? Font.Normal : Font.Bold
        font.features: {
            "tnum": 1
        }
        color: pill.kind === "soon" ? Theme.accent : pill.kind === "now" ? Theme.success : Theme.inkFaint
        renderType: Theme.textRendering
    }
}
