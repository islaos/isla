// The list's search field: "Search mail" with a / cap; Gmail's search words (from:, is:unread, has:attachment) run on Enter, Esc gives the keyboard back.
import QtQuick
import qs.apps.mail
import qs.apps.mail.view.kit
import qs.services.state
import qs.ui
import "../kit/glyphs.js" as G

Rectangle {
    id: field

    // The view's MailState.
    required property var mail
    readonly property string query: (MailStore.view || {}).query || ""
    readonly property bool active: query !== ""

    function focusInput() {
        input.forceActiveFocus();
        input.selectAll();
    }

    // Typing breaks the text binding; a query set elsewhere still shows.
    onQueryChanged: input.text = query

    height: 36
    radius: 18
    color: !input.activeFocus && mouse.containsMouse ? Theme.fillHover : Theme.fill
    border.width: input.activeFocus || active ? 1.5 : 0
    border.color: input.activeFocus ? Theme.accent : Theme.fillHover

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.IBeamCursor
        onPressed: mouse => {
            input.forceActiveFocus();
            mouse.accepted = false;
        }
    }

    Glyph {
        id: lens

        x: 12
        anchors.verticalCenter: parent.verticalCenter
        text: G.magnify
        size: 16
        color: Theme.inkDim
    }

    TextInput {
        id: input

        anchors.left: lens.right
        anchors.leftMargin: 8
        anchors.right: tail.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        text: field.query
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.ink
        selectionColor: Theme.accent
        selectedTextColor: Theme.inkOnAccent
        renderType: Theme.textRendering
        clip: true
        Accessible.name: qsTrId("mail.searchField.searchMail")
        Keys.onPressed: event => {
            const k = event.key;
            if (k === Qt.Key_Return || k === Qt.Key_Enter) {
                event.accepted = true;
                field.mail.triage.search(input.text);
                field.mail.keysRequested();
            } else if (k === Qt.Key_Escape) {
                event.accepted = true;
                input.text = field.query;
                field.mail.keysRequested();
            } else if (k === Qt.Key_Down) {
                event.accepted = true;
                field.mail.keysRequested();
                field.mail.move(1);
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === ""
            text: qsTrId("mail.searchField.searchMail")
            textFormat: Text.PlainText
            font: input.font
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    Row {
        id: tail

        anchors.right: parent.right
        anchors.rightMargin: field.active ? 4 : 10
        anchors.verticalCenter: parent.verticalCenter

        KeyCap {
            anchors.verticalCenter: parent.verticalCenter
            visible: !field.active && !input.activeFocus
            key: "/"
        }
        CircleButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: field.active
            diameter: 28
            quiet: true
            glyph: G.close
            glyphSize: 15
            label: qsTrId("mail.searchField.clearSearch")
            onClicked: field.mail.triage.search("")
        }
    }

    Connections {
        target: field.mail

        function onSearchFocusRequested() {
            field.focusInput();
        }
    }
}
