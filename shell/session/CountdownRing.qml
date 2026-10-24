// The countdown's 72 px ring: a 4 px accent run on the fill-hover track that shrinks linearly to nothing, moved only by rotations, with the action's glyph inside.
import QtQuick
import qs.services.state
import qs.ui

// HANDOFF "Slice 4": 72 px, 4 px stroke, `fillHover` track, `accent` run
// with round ends, from the top clockwise. No per-frame JavaScript and no
// geometry rebuilt per frame: each half of the run is a half ring drawn
// once into a layer and rotated inside a half-wide clip, and the two round
// ends are dots, one fixed at the top and one turning with the run's end.
// run() starts the animations that move those rotations over the time
// left; they run on Qt's animation driver alone.
Item {
    id: ring

    property string glyph
    readonly property real size: 72
    readonly property real stroke: 4

    // Starts from `left` of `total` ms and runs down to empty in `left`.
    function run(left, total) {
        anim.stop();
        const turn = 360 * Math.max(0, Math.min(1, left / total));
        const second = Math.max(0, turn - 180);
        const first = Math.min(turn, 180);
        endCap.rotation = turn;
        leftHalf.rotation = second;
        rightHalf.rotation = first;
        caps.visible = turn > 0;
        endTurn.from = turn;
        endTurn.duration = left;
        leftTurn.from = second;
        leftTurn.duration = turn > 0 ? left * second / turn : 0;
        rightTurn.from = first;
        rightTurn.duration = turn > 0 ? left * first / turn : 0;
        anim.start();
    }

    function stop() {
        anim.stop();
    }

    implicitWidth: size
    implicitHeight: size

    Rectangle {
        anchors.fill: parent
        radius: ring.size / 2
        color: "transparent"
        border.width: ring.stroke
        border.color: Theme.fillHover
    }

    // 0 to 180 degrees: the ring's left half, turning into the right clip.
    Item {
        x: ring.size / 2
        width: ring.size / 2
        height: ring.size
        clip: true

        HalfRing {
            id: rightHalf

            x: -ring.size / 2
            side: 0
        }
    }

    // 180 to 360 degrees: the ring's right half, turning into the left clip.
    Item {
        width: ring.size / 2
        height: ring.size
        clip: true

        HalfRing {
            id: leftHalf

            side: 1
        }
    }

    Item {
        id: caps

        anchors.fill: parent

        Dot {}

        Item {
            id: endCap

            anchors.fill: parent

            Dot {}
        }
    }

    Glyph {
        anchors.centerIn: parent
        size: 28
        color: Theme.ink
        text: ring.glyph
    }

    ParallelAnimation {
        id: anim

        onFinished: caps.visible = false

        NumberAnimation {
            id: endTurn

            target: endCap
            property: "rotation"
            to: 0
        }
        SequentialAnimation {
            NumberAnimation {
                id: leftTurn

                target: leftHalf
                property: "rotation"
                to: 0
            }
            NumberAnimation {
                id: rightTurn

                target: rightHalf
                property: "rotation"
                to: 0
            }
        }
    }

    // A round end of the run: a stroke-wide (4 px) dot at the top of the
    // 72 px ring.
    component Dot: Rectangle {
        x: (72 - 4) / 2
        width: 4
        height: 4
        radius: 2
        color: Theme.accent
    }

    // A full-size (72 px) item showing one half of the ring (`side` 0 the
    // left, 1 the right), rendered once into a layer so turning it is only
    // a transform.
    component HalfRing: Item {
        id: half

        property int side: 0

        width: 72
        height: 72
        layer.enabled: true
        layer.smooth: true

        Item {
            x: half.side * 36
            width: 36
            height: 72
            clip: true

            Rectangle {
                x: -half.side * 36
                width: 72
                height: 72
                radius: 36
                color: "transparent"
                border.width: 4
                border.color: Theme.accent
            }
        }
    }
}
