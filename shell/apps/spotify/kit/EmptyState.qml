// Empty and error states for Spotify's panes: a glyph disc, a title, a hint and at most one action.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.setup
import qs.services.state
import qs.ui

// Centered in whatever it fills. `tone: "danger"` tints the disc for
// errors. An empty `actionText` hides the action.
Item {
    id: empty

    property string glyph: Icons.info
    property string title
    property string text
    property string actionText
    property string tone: ""
    // A quiet action (fill, faint Enter hint) when false.
    property bool actionPrimary: true

    signal action

    Column {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -5
        width: Math.min(parent.width - 120, 380)
        spacing: 6

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 48
            height: 48
            radius: 24
            color: empty.tone === "danger" ? Theme.dangerTint : Theme.fill

            Glyph {
                anchors.centerIn: parent
                size: 22
                text: empty.glyph
                color: empty.tone === "danger" ? Theme.danger : Theme.inkDim
            }
        }

        // The disc's 6 px margin: a second column gap after it.
        Item {
            width: 1
            height: 0
        }

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: empty.title
            font.family: Theme.font
            font.pixelSize: Theme.fs(15)
            font.weight: Font.Bold
            lineHeight: Math.round(20 * Theme.text)
            lineHeightMode: Text.FixedHeight
            color: Theme.ink
            wrapMode: Text.Wrap
            renderType: Theme.textRendering
        }

        Text {
            width: parent.width
            visible: empty.text !== ""
            horizontalAlignment: Text.AlignHCenter
            text: empty.text
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            lineHeight: Math.round(18 * Theme.text)
            lineHeightMode: Text.FixedHeight
            color: Theme.inkDim
            wrapMode: Text.Wrap
            renderType: Theme.textRendering
        }

        Item {
            width: 1
            height: 4
            visible: empty.actionText !== ""
        }

        SetupPill {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: empty.actionText !== ""
            text: empty.actionText
            filled: empty.actionPrimary
            hint: "\u23ce"
            onClicked: empty.action()
        }
    }
}
