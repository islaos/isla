pragma ComponentBehavior: Bound

// The launcher's field: the mode's glyph, the text, the placeholder naming the prefixes, and the mode chips on the right.
import QtQuick
import qs.services.state
import qs.ui
import "modes.js" as Modes

// HANDOFF slice 12: 48 high, radius 20, `fill`, padding 0 8 0 16, gap 12;
// glyph 18 ink dim (search, emoticon in emoji mode, clipboard in
// clipboard mode); text 15, placeholder 13 ink faint. Keys the field does
// not use itself go to `keyPressed` (the launcher moves and activates), a
// chip's click to `chipClicked`, which sets the text.
Rectangle {
    id: field

    property string mode: "apps"
    property alias text: input.text

    signal keyPressed(var event)
    signal chipClicked(string prefix)

    function focusText() {
        input.forceActiveFocus();
    }

    implicitHeight: 48
    radius: 20
    color: Theme.fill

    // The focus ring (kit TextField): 2 px accent, 3 px out, fading in over 120 ms.
    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        radius: field.radius + 3
        color: "transparent"
        border.width: 2
        border.color: Theme.accent
        opacity: input.activeFocus ? 1 : 0
        visible: opacity > 0.001

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.reducedMotion ? 0 : 120
                easing.type: Easing.OutCubic
            }
        }
    }

    Glyph {
        id: glyph

        x: 16
        anchors.verticalCenter: parent.verticalCenter
        size: 18
        color: Theme.inkDim
        text: field.mode === "emoji" ? Theme.glyph.emoticon : field.mode === "clip" ? Theme.glyph.clipboard : Theme.glyph.search
    }

    TextInput {
        id: input

        x: glyph.x + 18 + 12
        width: chips.x - x - 12
        anchors.verticalCenter: parent.verticalCenter
        font.family: Theme.font
        font.pixelSize: Theme.fs(15)
        color: Theme.ink
        selectionColor: Theme.accentTint2
        selectedTextColor: Theme.ink
        cursorDelegate: Rectangle {
            width: 2
            radius: 1
            color: Theme.accent
        }
        clip: true
        focus: true
        Accessible.name: field.mode === "clip" ? qsTrId("launcher.launcherField.searchTheClipboard") : qsTrId("launcher.launcherField.searchAppsAndSettings")
        Keys.onPressed: event => field.keyPressed(event)

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            elide: Text.ElideRight
            visible: input.text === ""
            // Empty text in clipboard mode: the launcher opened in it (Super+V).
            text: field.mode === "clip" ? qsTrId("launcher.launcherField.searchTheClipboardBackspaceFor") : qsTrId("launcher.launcherField.searchAppsAndSettingsTo")
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    Row {
        id: chips

        x: parent.width - width - 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Repeater {
            model: Modes.chips()

            ModeChip {
                id: chip

                required property var modelData

                prefix: modelData.prefix
                glyph: Theme.glyph[modelData.glyphName]
                label: Modes.text(modelData.label)
                active: field.mode === chip.modelData.mode
                onClicked: field.chipClicked(chip.prefix)
            }
        }
    }
}
