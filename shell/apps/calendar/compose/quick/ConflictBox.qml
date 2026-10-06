// Quick add's 32 px conflict line (radius 12): green "Free at this time", red "Overlaps Daily (Work)", or a quiet hint.
import QtQuick
import qs.services.state
import qs.ui
import "../glyphs.js" as G

Rectangle {
    id: box

    // "ok" | "warn" | "idle"
    property string kind: "idle"
    property string text
    property string side
    readonly property color ink: kind === "ok" ? Theme.success : kind === "warn" ? Theme.danger : Theme.inkFaint

    implicitHeight: 32
    radius: 12
    color: kind === "ok" ? Theme.successTint : kind === "warn" ? Theme.dangerTint : Theme.fill

    Glyph {
        id: icon

        x: 12
        anchors.verticalCenter: parent.verticalCenter
        text: box.kind === "ok" ? G.checkCircle : box.kind === "warn" ? G.calAlert : G.clock
        size: 15
        color: box.ink
    }
    Text {
        anchors.left: icon.right
        anchors.leftMargin: 8
        anchors.right: sideText.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        text: box.text
        elide: Text.ElideRight
        font.family: Theme.font
        font.pointSize: Theme.pt(12.5)
        color: box.ink
        renderType: Theme.textRendering
    }
    Text {
        id: sideText

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: box.side
        font.family: Theme.font
        font.pointSize: Theme.pt(11.5)
        font.features: {
            "tnum": 1
        }
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
}
