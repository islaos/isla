// A Control center slider row: a 24 px glyph button (mute), the slider, and the value or a link to the page behind it.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.motion

// Concept `.vrow`: min height 48, padding 4 12, gap 12. The button's 18 px
// glyph lights to the accent under a moving pointer (colour only). At the
// right either the value (48 wide, 12 dim, tabular, right aligned) or,
// with `link`, a 136 px dim link ending in a chevron. Off `pressable` the
// glyph only labels the slider (Warmth, a monitor's brightness). Off
// `sliderEnabled` the slider alone fades and takes no input (a level not
// read yet), the button and link still work.
Item {
    id: row

    property string glyph
    property color glyphColor: Theme.ink
    property string buttonLabel
    property bool pressable: true
    property bool sliderEnabled: true
    property real value: 0
    property string valueText
    property string link
    property string sliderLabel
    // The hub keys' focus: "button", "slider", "link" or "".
    property string focusedPart: ""

    signal buttonClicked
    signal moved(real value)
    signal linkClicked

    function step(dir) {
        if (sliderEnabled)
            slider.step(dir);
    }

    width: parent ? parent.width : 0
    implicitHeight: 48

    Item {
        id: button

        x: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 24
        height: 24

        Accessible.role: row.pressable ? Accessible.Button : Accessible.NoRole
        Accessible.name: row.buttonLabel
        Accessible.onPressAction: row.buttonClicked()

        Glyph {
            anchors.centerIn: parent
            size: 18
            color: buttonMouse.hot && row.pressable ? Theme.accent : row.glyphColor
            text: row.glyph
        }
        Ring {
            shown: row.focusedPart === "button" && row.pressable
            cornerRadius: 12
        }
        MotionArea {
            id: buttonMouse

            anchors.fill: parent
            anchors.margins: -4
            enabled: row.pressable
            cursorShape: Qt.PointingHandCursor
            onClicked: row.buttonClicked()
        }
    }

    Slider {
        id: slider

        x: button.x + button.width + 12 - 8
        width: trail.x - 12 + 8 - x
        anchors.verticalCenter: parent.verticalCenter
        value: row.value
        enabled: row.sliderEnabled
        opacity: enabled ? 1 : 0.34
        label: row.sliderLabel
        focused: row.focusedPart === "slider"
        onMoved: v => row.moved(v)
    }

    Item {
        id: trail

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        width: row.link !== "" ? 136 : 48
        height: 24

        Text {
            anchors.fill: parent
            visible: row.link === ""
            horizontalAlignment: Text.AlignRight
            verticalAlignment: Text.AlignVCenter
            text: row.valueText
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.features: {
                "tnum": 1
            }
            color: Theme.inkDim
            renderType: Theme.textRendering
        }

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: row.link !== ""
            spacing: 4

            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, trail.width - 20)
                elide: Text.ElideRight
                text: row.link
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: linkMouse.hot ? Theme.ink : Theme.inkDim
                renderType: Theme.textRendering
            }
            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                size: 12
                color: linkMouse.hot ? Theme.ink : Theme.inkDim
                text: Theme.glyph.chevronRight
            }
        }

        Ring {
            shown: row.focusedPart === "link"
            cornerRadius: 8
        }
        MotionArea {
            id: linkMouse

            anchors.fill: parent
            enabled: row.link !== ""
            cursorShape: Qt.PointingHandCursor
            onClicked: row.linkClicked()
        }
    }
}
