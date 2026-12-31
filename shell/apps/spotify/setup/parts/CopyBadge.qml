// The "Copy" / "Copied" badge at the right of a copyable fact: a check and a label that pops in once copied.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.ui
import qs.services.state

Row {
    id: copyState

    property bool copied: false

    spacing: 4

    onCopiedChanged: if (copied && !Theme.reducedMotion)
        pop.restart()

    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        visible: copyState.copied
        size: 12
        color: Theme.accent
        text: Icons.check
    }
    Text {
        id: copyLabel

        anchors.verticalCenter: parent.verticalCenter
        text: copyState.copied ? qsTrId("spotify.copyBadge.copied") : qsTrId("spotify.copyBadge.copy")
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: copyState.copied ? Theme.accent : Theme.inkFaint
        renderType: Theme.textRendering
        transform: Translate {
            id: lift
        }
    }

    ParallelAnimation {
        id: pop

        NumberAnimation {
            target: copyLabel
            property: "opacity"
            from: 0
            to: 1
            duration: 220
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: lift
            property: "y"
            from: 4
            to: 0
            duration: 220
            easing.type: Easing.OutCubic
        }
    }
}
