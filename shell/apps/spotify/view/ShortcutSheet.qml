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

    // One key cap, KeyHint's look; glyph caps use the icon font at 11 px.
    component Cap: Rectangle {
        id: cap

        required property var modelData

        width: Math.max(height, capLabel.implicitWidth + 10)
        height: 18
        radius: 5
        color: Theme.fill

        // The cap's lower lip.
        Rectangle {
            x: cap.radius
            width: cap.width - 2 * cap.radius
            y: cap.height - 1
            height: 1
            color: Qt.alpha(Theme.ink, 0.12)
        }

        Text {
            id: capLabel

            anchors.centerIn: parent
            text: cap.modelData.text
            font.family: cap.modelData.glyph ? Theme.iconFont : Theme.font
            font.pixelSize: Theme.fs(11)
            font.weight: Font.Bold
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    // One shortcut: its label on the left, its combos on the right.
    component ShortcutRow: Item {
        id: shortcutRow

        required property var modelData

        width: 254
        height: Shortcuts.ROW

        Accessible.role: Accessible.StaticText
        Accessible.name: shortcutRow.modelData.spoken

        Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, shortcutRow.width - keys.width - 10)
            text: shortcutRow.modelData.label
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Qt.alpha(Theme.ink, 0.86)
            renderType: Theme.textRendering
        }

        Row {
            id: keys

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            Repeater {
                model: shortcutRow.modelData.combos

                delegate: Row {
                    id: combo

                    required property var modelData
                    required property int index

                    spacing: 4

                    // Alternatives are joined by a faint slash.
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: combo.index > 0
                        text: "/"
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(12)
                        color: Theme.inkFaint
                        renderType: Theme.textRendering
                    }

                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 3

                        Repeater {
                            model: combo.modelData

                            delegate: Cap {}
                        }
                    }
                }
            }
        }
    }

    // A titled group of shortcuts, revealed on its own beat.
    component ShortcutGroup: Reveal {
        id: group

        required property var modelData
        required property int index
        property int column: 0

        width: 254
        height: Shortcuts.groupHeight(modelData.rows.length)
        shown: sheet.shown
        delay: 70 + column * 30 + index * 40
        fromScale: 0.98

        Text {
            width: parent.width
            height: Shortcuts.GROUP
            verticalAlignment: Text.AlignVCenter
            text: group.modelData.title
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.weight: Font.Bold
            color: Theme.inkDim
            renderType: Theme.textRendering
        }

        Column {
            y: Shortcuts.GROUP

            Repeater {
                model: group.modelData.rows

                delegate: ShortcutRow {}
            }
        }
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
                text: "Keyboard shortcuts"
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
            label: "Close the shortcuts"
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
                keys: ["Esc"]
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "to close"
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }
    }
}
