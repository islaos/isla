pragma ComponentBehavior: Bound

// Spotify's keyboard shortcut sheet: a header, two columns of grouped shortcuts and an Esc footer.
import QtQuick
import qs.apps.spotify.kit
import qs.services.state
import qs.ui
import "shortcuts.js" as Shortcuts

// The `keys` presentation: 580 wide, two 254 wide columns at x 24 and 302.
// Every part dissolves in with `shown`, staggered like the mock.
Item {
    id: sheet

    property bool shown: false
    readonly property var model: Shortcuts.columns()

    signal close

    implicitWidth: 580
    implicitHeight: Shortcuts.sheetHeight()

    // Esc or "?" closes the sheet; every other key keeps its meaning.
    function handleKey(event) {
        if (event.key !== Qt.Key_Escape && event.text !== "?")
            return false;
        sheet.close();
        return true;
    }

    Reveal {
        width: sheet.width
        height: Shortcuts.HEAD
        shown: sheet.shown
        delay: 40
        fromScale: 0.97

        Row {
            x: 24
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                size: 18
                text: Shortcuts.keyboardGlyph
                color: Theme.inkDim
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTrId("spotify.shortcutSheet.keyboardShortcuts")
                font.family: Theme.font
                font.pixelSize: Theme.fs(18)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }
        }

        CircleButton {
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            diameter: 32
            glyphSize: 16
            dim: true
            glyph: Shortcuts.closeGlyph
            label: qsTrId("spotify.shortcutSheet.closeTheShortcuts")
            onClicked: sheet.close()
        }
    }

    Repeater {
        model: sheet.model

        delegate: Column {
            id: shortcutColumn

            required property var modelData
            required property int index

            x: 24 + index * (254 + 24)
            y: Shortcuts.HEAD
            width: 254
            spacing: Shortcuts.GROUP_GAP

            Repeater {
                model: shortcutColumn.modelData

                delegate: ShortcutGroup {
                    column: shortcutColumn.index
                    shown: sheet.shown
                }
            }
        }
    }

    Reveal {
        anchors.bottom: parent.bottom
        width: sheet.width
        height: Shortcuts.FOOT
        shown: sheet.shown
        delay: 160
        fromScale: 0.98

        Row {
            anchors.centerIn: parent
            spacing: 6

            KeyHint {
                anchors.verticalCenter: parent.verticalCenter
                keys: ["Esc"] // i18n: not text
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTrId("spotify.shortcutSheet.toClose")
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }
    }
}
