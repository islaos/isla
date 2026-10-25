pragma ComponentBehavior: Bound

// A call participant's round picture: initials until it loads, the green speaking ring, ringing halos, the muted badge.
import QtQuick
import Quickshell.Widgets
import qs.services.state
import qs.ui
import qs.ui.wave

// A round picture of someone in a call. Slack's picture when the report
// carries one, else the initials on a gradient picked by the name. While
// `ring` is on a green ring `ringWidth` wide sits `gap` pixels out (the
// surface shows through the gap); `breathing` makes it swell by a pixel,
// 1.1 s each way, like the mock's speaking ring. `muted` adds the red
// microphone badge at the bottom right, cut out of `cutout` (the surface
// under it). `halos` green rings, 2px wide from `haloInset` pixels out,
// swell to 1.45 and fade over 1.6 s (OutCubic), each half a loop behind
// the last: an incoming call ringing. Halos and ring animate their drawn
// properties directly, on this window's frames only (WaveLoop).
Item {
    id: avatar

    // {name, avatar} (SlackCalls' person, or an invite's `from`), or null.
    property var person: null
    property real size: 20
    property bool ring: false
    property real gap: 1.5
    property real ringWidth: 2
    property bool breathing: true
    property bool muted: false
    property color cutout: Theme.sheet
    property int halos: 0
    property real haloInset: 4

    readonly property string name: person ? person.name : ""
    readonly property bool breathingNow: ring && breathing && visible

    implicitWidth: size
    implicitHeight: size

    Repeater {
        model: avatar.halos

        delegate: Rectangle {
            id: halo

            required property int index
            // Each halo half a loop behind the last.
            readonly property int lead: index % 2 === 1 ? 800 : 0

            anchors.centerIn: parent
            width: avatar.size + 2 * (avatar.haloInset + 2)
            height: width
            radius: width / 2
            color: "transparent"
            border.width: 2
            border.color: Theme.successFill

            WaveLoop {
                target: halo
                prop: "scale"
                keys: [1, 1.45]
                durations: [1600]
                easings: [Easing.OutCubic]
                offset: halo.lead
                rest: 1
                running: avatar.visible
            }
            WaveLoop {
                target: halo
                prop: "opacity"
                keys: [0.75, 0]
                durations: [1600]
                easings: [Easing.OutCubic]
                offset: halo.lead
                rest: 0.75
                running: avatar.visible
            }
        }
    }

    Rectangle {
        id: speakRing

        anchors.fill: parent
        visible: avatar.ring
        // Qt clamps a radius to half the smaller side: a circle at any size.
        radius: 1000
        color: "transparent"
        border.color: Theme.successFill
    }

    // The speaking ring swells a pixel out and to 0.6 alpha, 1.1 s each way.
    WaveLoop {
        target: speakRing
        prop: "anchors.margins"
        keys: [-(avatar.gap + avatar.ringWidth), -(avatar.gap + avatar.ringWidth + 1), -(avatar.gap + avatar.ringWidth)]
        durations: [1100, 1100]
        easings: [Easing.InOutSine, Easing.InOutSine]
        rest: -(avatar.gap + avatar.ringWidth)
        running: avatar.breathingNow
    }
    WaveLoop {
        target: speakRing
        prop: "border.width"
        keys: [avatar.ringWidth, avatar.ringWidth + 1, avatar.ringWidth]
        durations: [1100, 1100]
        easings: [Easing.InOutSine, Easing.InOutSine]
        rest: avatar.ringWidth
        running: avatar.breathingNow
    }
    WaveLoop {
        target: speakRing
        prop: "opacity"
        keys: [1, 0.6, 1]
        durations: [1100, 1100]
        easings: [Easing.InOutSine, Easing.InOutSine]
        rest: 1
        running: avatar.breathingNow
    }

    ClippingRectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"

        Rectangle {
            id: tile

            readonly property real hue: CallStyle.hue(avatar.name)

            anchors.fill: parent
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: Qt.hsla(tile.hue, 0.46, 0.52, 1)
                }
                GradientStop {
                    position: 1
                    color: Qt.hsla((tile.hue + 28 / 360) % 1, 0.42, 0.34, 1)
                }
            }
        }

        Text {
            anchors.centerIn: parent
            visible: !picture.loaded
            text: CallStyle.initials(avatar.name, avatar.size)
            font.family: Theme.font
            font.pixelSize: Theme.fs(avatar.size >= 26 ? Math.round(avatar.size * 0.37) : 9)
            font.weight: Font.Bold
            // On the name's identity gradient (the same in every theme), not on a surface.
            color: Qt.rgba(1, 1, 1, 0.92)
            renderType: Theme.textRendering
        }

        Image {
            id: picture

            readonly property bool loaded: status === Image.Ready

            anchors.fill: parent
            source: avatar.person ? avatar.person.avatar : ""
            sourceSize.width: Math.ceil(avatar.size * 2)
            sourceSize.height: Math.ceil(avatar.size * 2)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            smooth: true
            mipmap: true
            opacity: loaded ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: 180
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    Rectangle {
        visible: avatar.muted
        x: avatar.size - width + 5
        y: avatar.size - height + 5
        width: 20
        height: 20
        radius: 10
        color: avatar.cutout

        Rectangle {
            anchors.centerIn: parent
            width: 16
            height: 16
            radius: 8
            color: Theme.danger

            Glyph {
                anchors.centerIn: parent
                size: 10
                color: Theme.inkOnDanger
                text: CallStyle.microphoneOff
            }
        }
    }
}
