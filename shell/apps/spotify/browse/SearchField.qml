pragma ComponentBehavior: Bound
// Browser search field: glyph, text input and placeholder; keys go to the view's handler.
import QtQuick
import qs.apps.spotify
import qs.services.state
import qs.ui

Item {
    id: field

    // function(event, inField) -> bool, owned by the view.
    property var keyHandler: null
    property alias text: input.text
    readonly property bool inputFocused: input.activeFocus

    // The field just took keyboard focus.
    signal entered

    function focusField(text) {
        if (text !== undefined)
            input.text = text;
        input.forceActiveFocus();
        input.cursorPosition = input.text.length;
    }

    Glyph {
        x: 22
        anchors.verticalCenter: parent.verticalCenter
        size: 19
        color: input.activeFocus ? Theme.ink : Theme.inkDim
        text: Icons.search
    }

    TextInput {
        id: input

        x: 52
        width: parent.width - x - 22
        anchors.verticalCenter: parent.verticalCenter
        font.family: Theme.font
        font.pixelSize: 17
        color: Theme.ink
        selectionColor: Qt.alpha(Theme.accent, 0.45)
        selectedTextColor: Theme.ink
        cursorDelegate: Rectangle {
            width: 2
            radius: 1
            color: Theme.accent
            visible: input.activeFocus
        }
        clip: true
        Accessible.name: "Search Spotify"

        Keys.onPressed: event => {
            if (field.keyHandler && field.keyHandler(event, true))
                event.accepted = true;
        }
        onActiveFocusChanged: {
            if (activeFocus)
                field.entered();
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === ""
            text: "Search songs, artists, albums and playlists"
            font: input.font
            color: Theme.inkFaint
            renderType: Text.NativeRendering
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.IBeamCursor
            visible: !input.activeFocus
            onClicked: field.focusField()
        }
    }
}
