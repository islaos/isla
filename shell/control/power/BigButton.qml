// A Power page button 80 px tall: a 20 px glyph over its bold name (and a keybind under it), on the fill, or on the accent while it is the selected mode.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.ui
import qs.ui.motion

// HANDOFF "Slice 4": radius 14, `fill`; a mode button's glyph 20 sits 8
// above its name (13 bold); a session button (`compact`) has its glyph 4
// above a 12 bold name, then the key 11 in `inkFaint`. `selected`: `accent`
// with `inkOnAccent`, no hover. Hover `fillHover` faded in over the fill;
// pressed, `fillPress` over it and the face scales to 0.97 (the hit area
// stays). Off its `available` it fades to 0.34 and takes no input.
Item {
    id: button

    property string glyph
    property color glyphColor: Theme.ink
    property string title
    property string key
    property bool compact: false
    property bool selected: false
    property bool focused: false
    property bool available: true

    signal clicked

    function press() {
        if (available)
            clicked();
    }

    implicitHeight: 80
    opacity: available ? 1 : 0.34

    Accessible.role: Accessible.Button
    Accessible.name: title
    Accessible.checked: selected
    Accessible.onPressAction: press()

    Rectangle {
        id: face

        anchors.fill: parent
        radius: 14
        color: button.selected ? Theme.accent : Theme.fill
        scale: mouse.pressed ? 0.97 : 1

        Behavior on scale {
            enabled: !Theme.reducedMotion

            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }

        HoverFill {
            radius: 14
            color: Theme.fillHover
            under: Theme.fill
            on: !button.selected && mouse.hot && !mouse.pressed
        }
        HoverFill {
            radius: 14
            color: Theme.fillPress
            under: button.selected ? "transparent" : Theme.fill
            on: mouse.pressed
            instant: true
        }

        Column {
            anchors.centerIn: parent
            width: parent.width - 8
            spacing: button.compact ? 4 : 8

            Glyph {
                anchors.horizontalCenter: parent.horizontalCenter
                bottomPadding: button.compact ? 4 : 0
                size: 20
                color: button.selected ? Theme.inkOnAccent : button.glyphColor
                text: button.glyph
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                // A word wider than the button shrinks to fit (a longer
                // language at a large text size).
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 9
                text: button.title
                textFormat: Text.PlainText
                font.family: Theme.font
                font.pixelSize: Theme.fs(button.compact ? 12 : 13)
                font.weight: Font.Bold
                color: button.selected ? Theme.inkOnAccent : Theme.ink
                renderType: Theme.textRendering
            }
            Text {
                width: parent.width
                visible: button.key !== ""
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: button.key
                textFormat: Text.PlainText
                font.family: Theme.font
                font.pixelSize: Theme.fs(11)
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }
    }

    Ring {
        shown: button.focused && button.available
        cornerRadius: 14
    }

    MotionArea {
        id: mouse

        anchors.fill: parent
        enabled: button.available
        cursorShape: Qt.PointingHandCursor
        onClicked: button.press()
    }
}
