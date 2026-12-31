pragma ComponentBehavior: Bound
// Browser search field: glyph, input, placeholder, clear button with an Esc cap, and the debounce bar.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.browse.results
import qs.apps.spotify.kit
import qs.services.state
import qs.ui

// 52 tall: a raised 40 px capsule 10 px in from the sides, magnify 19 at
// x 22, the input (400 17/22) after a 12 px gap, and while there is text
// the clear button and an Esc cap at the right. `busy` runs a 2 px accent
// sweep along the bottom (the debounce before asking Spotify). Keys go to
// the view's handler first.
Item {
    id: field

    // function(event, inField) -> bool, owned by the view.
    property var keyHandler: null
    property alias text: input.text
    property bool busy: false
    readonly property bool inputFocused: input.activeFocus

    // The field just took keyboard focus.
    signal entered

    function focusField(text) {
        if (text !== undefined)
            input.text = text;
        input.forceActiveFocus();
        input.cursorPosition = input.text.length;
    }

    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        anchors.topMargin: 6
        anchors.bottomMargin: 6
        radius: 20
        color: Theme.raised
    }

    Glyph {
        id: magnify

        x: 22
        width: 14
        anchors.verticalCenter: parent.verticalCenter
        size: 19
        color: input.activeFocus ? Theme.ink : Theme.inkDim
        text: Icons.search
    }

    TextInput {
        id: input

        x: magnify.x + magnify.width + 12
        width: (clear.visible ? clear.x - 12 : field.width - 12) - x
        height: 32
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 1
        verticalAlignment: TextInput.AlignVCenter
        font.family: Theme.font
        font.pixelSize: Theme.fs(17)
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
        Accessible.name: qsTrId("spotify.searchField.searchSpotify")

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
            text: qsTrId("spotify.searchField.searchSongsArtistsAlbumsAnd")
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

    IconButton {
        id: clear

        x: esc.x - 12 - width
        anchors.verticalCenter: parent.verticalCenter
        visible: input.text !== ""
        glyph: Icons.clearField
        label: qsTrId("spotify.searchField.clearTheSearch")
        onClicked: field.focusField("")
    }

    KeyHint {
        id: esc

        x: field.width - 12 - width
        anchors.verticalCenter: parent.verticalCenter
        visible: input.text !== ""
        keys: ["Esc"] // i18n: not text
    }

    SearchSweep {
        busy: field.busy
    }
}
