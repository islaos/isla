// The toolbar's search field: "Search events" with a / cap; while searching, an accent ring, the result count and a close button.
import QtQuick
import qs.apps.calendar.view.kit
import qs.services.state
import qs.ui
import "../kit/glyphs.js" as G

Rectangle {
    id: field

    required property var view
    // Key events the field does not keep (Up, Down, Enter, Esc) go here.
    required property var keys
    readonly property int count: view.resultEvents.length

    function focusInput() {
        input.forceActiveFocus();
    }

    height: 34
    radius: 17
    color: !view.searching && mouse.containsMouse ? Theme.fillHover : Theme.fill
    border.width: view.searching ? 1.5 : 0
    border.color: Theme.accent

    // At rest the whole field is one button that opens search; searching, the input takes the clicks.
    MouseArea {
        id: mouse

        anchors.fill: parent
        z: 1
        visible: !field.view.searching
        hoverEnabled: true
        cursorShape: Qt.IBeamCursor
        onClicked: field.view.openSearch("")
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
        // The query lives in the view (scenes and keys set it too); typing writes it back.
        text: field.view.search
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.ink
        selectionColor: Theme.accentTint
        clip: true
        onTextEdited: field.view.setSearch(text)
        Keys.onPressed: event => {
            const k = event.key;
            if (k === Qt.Key_Up || k === Qt.Key_Down || k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Escape)
                event.accepted = field.keys.handleKey(event);
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === ""
            text: qsTrId("calendar.searchField.searchEvents")
            font: input.font
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    Row {
        id: tail

        anchors.right: parent.right
        anchors.rightMargin: field.view.searching ? 3 : 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: field.view.searching && field.view.search.trim() !== ""
            text: qsTrId("calendar.searchField.nResultS", field.count)
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
        KeyCap {
            anchors.verticalCenter: parent.verticalCenter
            visible: !field.view.searching
            key: "/"
        }
        CircleButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: field.view.searching
            diameter: 28
            quiet: true
            glyph: G.close
            glyphSize: 15
            label: qsTrId("calendar.searchField.closeSearchEsc")
            onClicked: field.view.closeSearch(false)
        }
    }

    Connections {
        target: field.view

        function onSearchFocusRequested() {
            field.focusInput();
        }
        // Typing breaks the text binding; a query set from outside still shows.
        function onSearchChanged() {
            if (input.text !== field.view.search)
                input.text = field.view.search;
        }
    }
}
