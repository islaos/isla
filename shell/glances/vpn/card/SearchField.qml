pragma ComponentBehavior: Bound

// The VPN card's search field: a lens, the query and its placeholder; its keys go to the country picker first.
import QtQuick
import qs.services.state
import qs.ui
import "../words.js" as Words

// 40 tall, radius 20, on the fill like the list box under it.
Rectangle {
    id: field

    // function(event) -> bool, owned by the picker.
    property var keyHandler: null
    property alias text: input.text

    function focusField() {
        input.forceActiveFocus();
        input.cursorPosition = input.text.length;
    }

    height: 40
    radius: 20
    color: Theme.fill

    Glyph {
        id: lens

        x: 14
        width: 18
        anchors.verticalCenter: parent.verticalCenter
        size: 16
        color: input.activeFocus ? Theme.ink : Theme.inkDim
        text: Words.glyph("search") // i18n: not text
    }

    TextInput {
        id: input

        x: lens.x + lens.width + 10
        width: field.width - x - 14
        height: 30
        anchors.verticalCenter: parent.verticalCenter
        verticalAlignment: TextInput.AlignVCenter
        font.family: Theme.font
        font.pixelSize: Theme.fs(13.5)
        color: Theme.ink
        selectionColor: Theme.accentTint2
        selectedTextColor: Theme.ink
        cursorDelegate: Rectangle {
            width: 2
            radius: 1
            color: Theme.accent
            visible: input.activeFocus
        }
        clip: true
        Accessible.name: qsTrId("glances.searchField.searchCountries")

        Keys.onPressed: event => {
            if (field.keyHandler && field.keyHandler(event))
                event.accepted = true;
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === ""
            text: qsTrId("glances.searchField.searchCountries")
            font: input.font
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.IBeamCursor
            visible: !input.activeFocus
            onClicked: field.focusField()
        }
    }
}
