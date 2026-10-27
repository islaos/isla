pragma ComponentBehavior: Bound

// The Settings app's Features search: a full-width field that filters the list as you type, the count of what it shows beside it; Esc clears the words, then closes the app, and Down or Tab hand the keys to the list.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.switcher
import qs.ui

// 40 high, radius 20, `input`, the 18 px search glyph dim at 14, 13 px
// words, a faint placeholder, the 2 px accent ring while typing; the
// count 12 dim on its right.
Item {
    id: field

    property string query: ""
    property string count: ""
    property bool focused: false

    signal leave(int dir)
    signal escaped

    function focusInput() {
        input.forceActiveFocus();
        input.cursorPosition = input.text.length;
    }

    implicitHeight: 40

    Rectangle {
        id: box

        width: field.width - counter.implicitWidth - 12
        height: 40
        radius: 20
        color: Theme.input

        Rectangle {
            anchors.fill: parent
            anchors.margins: -2
            radius: 22
            color: "transparent"
            border.width: 2
            border.color: Theme.accent
            visible: input.activeFocus
        }

        Glyph {
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            size: 18
            color: Theme.inkDim
            text: Theme.glyph.search
        }

        TextInput {
            id: input

            x: 44
            width: (esc.visible ? esc.x - 8 : parent.width - 16) - x
            height: 24
            anchors.verticalCenter: parent.verticalCenter
            verticalAlignment: TextInput.AlignVCenter
            maximumLength: 80
            onTextChanged: field.query = text.trim()
            inputMethodHints: Qt.ImhNoPredictiveText
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.ink
            selectionColor: Theme.accentTint2
            selectedTextColor: Theme.ink
            clip: true
            cursorDelegate: Rectangle {
                width: 2
                radius: 1
                color: Theme.accent
                visible: input.activeFocus
            }

            Accessible.role: Accessible.EditableText
            Accessible.name: "Search features"
            Keys.onEscapePressed: {
                if (input.text === "")
                    field.escaped();
                else
                    input.text = "";
            }
            Keys.onTabPressed: field.leave(1)
            Keys.onDownPressed: field.leave(1)
            Keys.onBacktabPressed: field.leave(-1)

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text === ""
                text: "Search features"
                font: input.font
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }

        Keycap {
            id: esc

            x: parent.width - width - 10
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text !== ""
            key: "Esc"
        }

        Ring {
            shown: field.focused && !input.activeFocus
            cornerRadius: 20
        }
    }

    Text {
        id: counter

        x: field.width - width
        anchors.verticalCenter: box.verticalCenter
        text: field.count
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
