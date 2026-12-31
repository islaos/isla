// The form's description box: 70 px, radius 14, 13 px text, scrolls when longer.
import QtQuick
import qs.services.state
import qs.ui.scroll

Rectangle {
    id: box

    property string text

    signal edited(string value)
    // Keys the form wants first (Ctrl+Enter).
    signal keyPressed(KeyEvent event)

    implicitHeight: 70
    radius: 14
    color: Theme.fill
    border.width: edit.activeFocus ? 1.5 : 0
    border.color: Theme.accent
    onTextChanged: {
        if (edit.text !== text)
            edit.text = text;
    }

    Flickable {
        id: flick

        x: 12
        y: 8
        width: parent.width - 24
        height: parent.height - 16
        contentHeight: edit.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        TextEdit {
            id: edit

            width: flick.width
            wrapMode: TextEdit.Wrap
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.ink
            selectionColor: Theme.accent
            selectedTextColor: Theme.inkOnAccent
            renderType: Theme.textRendering
            Accessible.name: qsTrId("calendar.notesBox.description")
            Component.onCompleted: text = box.text
            onTextChanged: {
                if (text !== box.text)
                    box.edited(text);
            }
            onCursorRectangleChanged: {
                if (cursorRectangle.y + cursorRectangle.height > flick.contentY + flick.height)
                    flick.contentY = cursorRectangle.y + cursorRectangle.height - flick.height;
            }
            Keys.onPressed: event => box.keyPressed(event)

            Text {
                visible: edit.text === ""
                text: qsTrId("calendar.notesBox.addDescription")
                font: edit.font
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }

        EdgeScroll {}
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.IBeamCursor
        onPressed: mouse => {
            edit.forceActiveFocus();
            mouse.accepted = false;
        }
    }
}
