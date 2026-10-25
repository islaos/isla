// One shader in the picker's grid: its frozen poster at 16:9, moving only under the pointer, the Shader badge, the name over its foot, the selected and hover rings.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.services.wallpaper
import qs.ui
import qs.ui.motion

// The look of WallpaperTile (radius 14, the name 12 bold white over a soft
// dark fade, a 3 px `accent` ring when selected, a 2 px `fillHover` ring
// faded by opacity on hover, the face scaled to 0.97 while pressed), plus
// the badge: the motionPlay glyph and "Shader", 11 bold white on a 42%
// black pill 8 in from the top left corner. The picture is the shader
// itself (NativeShader, only when Isla.Wallpaper loaded, else the raised
// box), drawn once at time 0 like its poster and left alone: a still
// costs nothing. Under the pointer its clock runs at the reduced rate,
// waking only the window the picker is in; leaving, it goes back to 0.
// Reduced motion keeps it still. No clipping layer: the shader rounds
// its own corners (`radius`) and the foot's fade is a rounded Rectangle,
// so a moving tile costs its window one frame per step.
Item {
    id: tile

    required property var shader
    property bool selected: false
    property bool focused: false
    property bool available: true

    signal picked

    opacity: available ? 1 : 0.34

    Accessible.role: Accessible.RadioButton
    Accessible.name: shader.title
    Accessible.checkable: true
    Accessible.checked: selected
    Accessible.onPressAction: picked()

    Item {
        id: face

        anchors.fill: parent
        scale: mouse.pressed && !Theme.reducedMotion ? 0.97 : 1

        Behavior on scale {
            enabled: !Theme.reducedMotion

            NumberAnimation {
                duration: 120
                easing.type: Easing.OutCubic
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: 14
            // Under the shader's own soft corners it would show as a rim.
            color: picture.fx ? "transparent" : Theme.raised

            Loader {
                id: picture

                readonly property bool moving: mouse.hot && tile.available && !Theme.reducedMotion
                // The loaded NativeShader, untyped: it comes by URL.
                readonly property var fx: item

                anchors.fill: parent
                active: ShaderKit.ok
                sourceComponent: ShaderKit.ok ? ShaderKit.effect : null
                onMovingChanged: if (fx && !moving)
                    fx.rewind()
                onLoaded: {
                    item.name = Qt.binding(() => tile.shader.name);
                    item.dark = Qt.binding(() => Theme.dark);
                    item.playing = Qt.binding(() => picture.moving);
                    item.radius = 14;
                }
            }

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 40
                // Its top corners round where the fade is still clear.
                radius: 14
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: Qt.rgba(0, 0, 0, 0)
                    }
                    GradientStop {
                        position: 1
                        color: Qt.rgba(0, 0, 0, 0.45)
                    }
                }
            }

            Rectangle {
                x: 8
                y: 8
                width: badge.implicitWidth + 14
                height: 20
                radius: 10
                color: Qt.rgba(0, 0, 0, 0.42)

                Row {
                    id: badge

                    x: 6
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    Glyph {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 13
                        color: "white"
                        text: Theme.glyph.motionPlay
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Shader"
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(11)
                        font.weight: Font.Bold
                        color: "white"
                        renderType: Theme.textRendering
                    }
                }
            }

            Text {
                x: 12
                width: parent.width - 24
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 8
                elide: Text.ElideRight
                text: tile.shader.title
                textFormat: Text.PlainText
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                font.weight: Font.Bold
                color: "white"
                renderType: Theme.textRendering
            }
        }

        // Hover: a 2 px ring, faded by opacity.
        Rectangle {
            anchors.fill: parent
            radius: 14
            color: "transparent"
            border.width: 2
            border.color: Theme.fillHover
            opacity: mouse.hot && !tile.selected ? 1 : 0
            visible: opacity > 0.001

            Behavior on opacity {
                enabled: !Theme.reducedMotion

                NumberAnimation {
                    duration: 120
                    easing.type: Easing.OutCubic
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: 14
            color: "transparent"
            border.width: 3
            border.color: Theme.accent
            visible: tile.selected
        }

        Ring {
            shown: tile.focused
            cornerRadius: 14
        }
    }

    MotionArea {
        id: mouse

        anchors.fill: parent
        enabled: tile.available
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.picked()
    }
}
