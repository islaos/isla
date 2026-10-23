// One glance chip of edit mode: glyph, name and the eye, jiggling; dragged sideways to reorder.
import QtQuick
import QtQuick.Effects
import qs.glances
import qs.services.state
import qs.ui

// The mock's .f-chip: 36 px, radius 18, fill, padding 0 6 0 11 (Home,
// which has no eye, 0 12 0 11), gap 5, glyph 15, name 13 bold, the eye a
// 26 px round button ("Show in pill" / "Home only"). Home only:
// transparent with a 1 px ring, glyph and name at 0.38. Jiggles ±1.3 deg
// (250 ms alternate, a random phase; still
// under reduced motion). Lifted: scale 1.08, 1 px lower, a shadow, no
// jiggle. The editor places it (`x`) and handles its drag.
Item {
    id: chip

    required property string name
    property bool homeOnly: false
    property bool lifted: false
    property bool focusRing: false
    property bool jiggling: false

    readonly property var def: Glances.def(name)
    readonly property bool hasEye: def !== null && def.hideable

    signal eyeClicked
    // Pointer drag on the chip, in window x.
    signal grabbed(real x)
    signal dragged(real x)
    signal dropped

    implicitWidth: inner.implicitWidth
    implicitHeight: 36
    z: lifted ? 2 : 0

    // Under the content, so the eye keeps its own clicks.
    MouseArea {
        anchors.fill: parent
        preventStealing: true
        cursorShape: chip.lifted ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        onPressed: mouse => chip.grabbed(mapToItem(null, mouse.x, mouse.y).x)
        onPositionChanged: mouse => chip.dragged(mapToItem(null, mouse.x, mouse.y).x)
        onReleased: chip.dropped()
        onCanceled: chip.dropped()
    }

    RectangularShadow {
        anchors.fill: inner
        radius: 18
        blur: 16
        offset.y: 6
        color: Theme.shadow
        visible: chip.lifted
        scale: inner.scale
    }

    Rectangle {
        id: inner

        implicitWidth: 11 + content.implicitWidth + (chip.hasEye ? 6 : 12)
        width: implicitWidth
        height: 36
        radius: 18
        y: chip.lifted ? 1 : 0
        scale: chip.lifted ? 1.08 : 1
        color: chip.lifted ? Theme.fillHover : chip.homeOnly ? "transparent" : Theme.fill
        border.width: chip.homeOnly && !chip.lifted ? 1 : 0
        border.color: Theme.fillHover

        Row {
            id: content

            x: 11
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                size: 15
                text: chip.def ? chip.def.glyph : ""
                color: chip.homeOnly ? Theme.inkDisabled : Theme.ink
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: chip.def ? chip.def.label : chip.name
                color: chip.homeOnly ? Theme.inkDisabled : Theme.ink
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                font.bold: true
                renderType: Theme.textRendering
            }

            Rectangle {
                width: 26
                height: 26
                radius: 13
                visible: chip.hasEye
                anchors.verticalCenter: parent.verticalCenter
                color: eye.containsMouse ? Theme.fillHover : "transparent"
                Accessible.role: Accessible.Button
                Accessible.name: chip.homeOnly ? "Show in pill" : "Home only"
                Accessible.onPressAction: chip.eyeClicked()

                Glyph {
                    anchors.centerIn: parent
                    size: 15
                    // The mock keeps the open eye; the dimmed chip says Home only.
                    text: String.fromCodePoint(0xF0208)
                    color: eye.containsMouse ? Theme.ink : Theme.inkDim
                }

                MouseArea {
                    id: eye

                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: chip.eyeClicked()
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: -3
            radius: 21
            color: "transparent"
            border.width: 2
            border.color: Theme.accent
            visible: chip.focusRing
        }
    }

    SequentialAnimation {
        running: chip.jiggling && !chip.lifted && chip.visible && !Theme.reducedMotion
        loops: Animation.Infinite
        onRunningChanged: {
            if (!running)
                inner.rotation = 0;
        }

        PauseAnimation {
            duration: Math.round(Math.random() * 250)
        }
        SequentialAnimation {
            loops: Animation.Infinite

            NumberAnimation {
                target: inner
                property: "rotation"
                from: -1.3
                to: 1.3
                duration: 250
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: inner
                property: "rotation"
                from: 1.3
                to: -1.3
                duration: 250
                easing.type: Easing.InOutSine
            }
        }
    }
}
