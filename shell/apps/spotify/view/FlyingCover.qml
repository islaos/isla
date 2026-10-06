// The one cover of the Spotify view: springs between the presentations' anchors and crossfades on track change.
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.apps.spotify.player
import qs.services.state
import qs.ui

// `anchor` is { x, y, size, r } in the view (player 72 at 20,18 r14; lyrics
// 44 at 20,12 r9; mini 44 at 18,H-62 r9) or null to hide it. Position, size
// and radius chase it on one spring (0.46/0.82, a little softer than the
// island, so it lands just after it). The art is drawn at 72 and scaled, so
// a flight never re-lays out or reloads the image. A new track fades in
// over the old one from scale 1.08 (360 ms OutCubic); reduced motion keeps
// a plain 120 ms fade. Offline (`faded`) the art loses its color and
// drops to 70% over 400 ms; the effect layer exists only while it shows.
Item {
    id: cover

    property var anchor: null
    property bool faded: false
    property real grey: faded ? 1 : 0

    Behavior on grey {
        NumberAnimation {
            duration: 400
            easing.type: Easing.OutCubic
        }
    }

    readonly property real base: 72
    readonly property bool hidden: anchor === null
    readonly property var track: Spotify.track
    readonly property string artKey: track ? track.image : "none" + Spotify.stateKnown

    signal clicked

    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    Keys.onSpacePressed: clicked()

    function place() {
        if (anchor === null)
            return;
        // Appearing (from hidden): land in place, no flight.
        const snap = opacity < 0.01;
        for (const [s, v] of [[sx, anchor.x], [sy, anchor.y], [ss, anchor.size], [sr, anchor.r]]) {
            s.target = v;
            if (snap)
                s.snap();
        }
    }

    onAnchorChanged: place()
    Component.onCompleted: place()

    opacity: hidden ? 0 : 1
    Behavior on opacity {
        NumberAnimation {
            duration: 200
            easing.type: Easing.OutCubic
        }
    }

    Spring {
        id: sx

        response: 0.46
        dampingFraction: 0.82
        epsilon: 0.1
    }
    Spring {
        id: sy

        response: 0.46
        dampingFraction: 0.82
        epsilon: 0.1
    }
    Spring {
        id: ss

        response: 0.46
        dampingFraction: 0.82
        epsilon: 0.1
    }
    Spring {
        id: sr

        response: 0.46
        dampingFraction: 0.82
        epsilon: 0.05
    }

    // The art at 72, scaled to the spring's size.
    Item {
        id: art

        objectName: "flyingCoverArt"

        x: sx.value
        y: sy.value
        width: cover.base
        height: cover.base
        visible: cover.opacity > 0.01
        transform: Scale {
            xScale: Math.max(0.01, ss.value) / cover.base
            yScale: Math.max(0.01, ss.value) / cover.base
        }

        RectangularShadow {
            anchors.fill: parent
            radius: sr.value * cover.base / Math.max(1, ss.value)
            blur: 18
            offset.y: 6
            color: Qt.rgba(0, 0, 0, 0.45)
        }

        CoverLayers {
            anchors.fill: parent
            key: cover.artKey
            radius: sr.value * cover.base / Math.max(1, ss.value)
            opacity: 1 - 0.3 * cover.grey
            layer.enabled: cover.grey > 0.001
            layer.effect: MultiEffect {
                saturation: -cover.grey
            }
        }
    }

    // Unscaled frame for the pointer, the hover hairline and the focus ring.
    Item {
        x: sx.value
        y: sy.value
        width: ss.value
        height: ss.value
        visible: !cover.hidden
        Accessible.role: Accessible.Button
        Accessible.name: "Open the album"
        Accessible.description: cover.track ? cover.track.album : ""
        Accessible.onPressAction: cover.clicked()

        Rectangle {
            anchors.fill: parent
            radius: sr.value
            color: "transparent"
            border.width: 1
            border.color: Qt.alpha(Theme.ink, 0.18)
            visible: mouse.containsMouse
        }

        FocusRing {
            shown: cover.activeFocus
            radius: sr.value
        }

        MouseArea {
            id: mouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: cover.clicked()
        }
    }
}
