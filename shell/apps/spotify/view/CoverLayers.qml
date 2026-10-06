pragma ComponentBehavior: Bound

// The flying cover's art: two CoverArt slots that crossfade when the track's art changes.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.player
import qs.services.state

// On a new `key` the idle slot takes the new art and fades in on top from
// scale 1.08 (360 ms OutCubic) while the old one fades out under it
// (300 ms InQuad). Reduced motion: a 120 ms fade, no scale. The art itself
// is Spotify's track, the empty tile (nothing playing) or the skeleton
// (connecting).
Item {
    id: layers

    property string key: ""
    property real radius: 14
    property int front: 0
    property bool swapped: false

    function swap() {
        swapped = true;
        const incoming = front === 0 ? b : a;
        const outgoing = front === 0 ? a : b;
        incoming.take();
        incoming.z = 1;
        outgoing.z = 0;
        front = front === 0 ? 1 : 0;
        fadeIn.target = incoming;
        fadeOut.target = outgoing;
        const reduced = Theme.reducedMotion;
        fadeIn.duration = reduced ? 120 : 360;
        grow.target = incoming;
        grow.from = reduced ? 1 : 1.08;
        crossfade.restart();
    }

    onKeyChanged: swap()
    Component.onCompleted: {
        if (!swapped)
            a.take();
    }

    component Slot: CoverArt {
        property var shownTrack: null
        property bool connecting: false

        function take() {
            shownTrack = Spotify.track;
            connecting = !Spotify.stateKnown;
        }

        anchors.fill: parent
        radius: layers.radius
        source: shownTrack ? shownTrack.image : ""
        seed: shownTrack ? shownTrack.album : ""
        tone: shownTrack ? "transparent" : Theme.raisedHigh
        glyph: shownTrack || connecting ? Icons.note : Icons.spotify
        glyphSize: 30
        skeleton: connecting
    }

    Slot {
        id: a
    }
    Slot {
        id: b

        opacity: 0
    }

    ParallelAnimation {
        id: crossfade

        NumberAnimation {
            id: fadeIn

            property: "opacity"
            from: 0
            to: 1
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            id: grow

            property: "scale"
            to: 1
            duration: 360
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            id: fadeOut

            property: "opacity"
            to: 0
            duration: 300
            easing.type: Easing.InQuad
        }
    }
}
