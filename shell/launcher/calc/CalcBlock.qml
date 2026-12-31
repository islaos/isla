// The launcher's calculator result: the calculator glyph, "42 km = 26.10 mi" in tabular digits, and "Enter copies the result" while Enter would copy it.
import QtQuick
import qs.control.states
import qs.launcher.parts
import qs.services.launcher
import qs.services.state
import qs.ui
import qs.ui.motion

// HANDOFF slice 12: padding 16, radius 20, `raised`; the glyph 20 in the
// accent, the line 20 px bold with tabular digits, the hint on the right.
// A click copies too.
Rectangle {
    id: block

    // Enter copies it now (the selection is on it).
    property bool current: true

    signal clicked

    implicitHeight: 60
    radius: 20
    color: Theme.raised

    HoverFill {
        radius: 20
        color: Theme.fill
        on: mouse.hot && !mouse.pressed
    }

    Glyph {
        id: glyph

        x: 16
        anchors.verticalCenter: parent.verticalCenter
        size: 20
        color: Theme.accent
        text: Theme.glyph.calculator
    }

    Text {
        x: glyph.x + 20 + 12
        anchors.verticalCenter: parent.verticalCenter
        width: hint.x - 12 - x
        elide: Text.ElideMiddle
        text: Calculator.left + " = " + Calculator.result
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(20)
        font.weight: Font.Bold
        font.features: {
            "tnum": 1
        }
        color: Theme.ink
        renderType: Theme.textRendering
    }

    KeyHint {
        id: hint

        x: parent.width - width - 16
        anchors.verticalCenter: parent.verticalCenter
        opacity: block.current ? 1 : 0
        keys: [["Enter", qsTrId("launcher.calcBlock.copiesTheResult")]] // i18n: not text
    }

    // Enter asked for an answer that is still computing (Calculator.copy).
    LoadingBar {
        x: 16
        y: parent.height - 10
        width: parent.width - 32
        visible: Calculator.waiting
        label: qsTrId("launcher.calcBlock.calculating")
    }

    MotionArea {
        id: mouse

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: block.clicked()
    }
}
