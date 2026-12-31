// The composer's plain text body: a growing text area (96 to 240 px, then it scrolls) with a placeholder; Ctrl+Enter sends.
import QtQuick
import qs.services.state
import qs.ui.scroll

Flickable {
    id: editor

    property alias text: area.text

    signal edited(string text)
    signal sendWanted

    function focusText() {
        area.forceActiveFocus();
    }

    implicitHeight: Math.max(96, Math.min(240, area.implicitHeight))
    contentHeight: area.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    TextEdit {
        id: area

        width: editor.width
        wrapMode: TextEdit.Wrap
        textFormat: TextEdit.PlainText
        topPadding: 6
        bottomPadding: 6
        font.family: Theme.font
        font.pixelSize: Theme.fs(13.5)
        color: Theme.ink
        selectionColor: Theme.accent
        selectedTextColor: Theme.inkOnAccent
        selectByMouse: true
        renderType: Theme.textRendering
        Accessible.name: qsTrId("mail.bodyEditor.message")
        onTextChanged: if (activeFocus)
            editor.edited(text)
        // Keeps the caret in view while typing.
        onCursorRectangleChanged: {
            const r = cursorRectangle;
            if (r.y < editor.contentY)
                editor.contentY = r.y;
            else if (r.y + r.height > editor.contentY + editor.height)
                editor.contentY = r.y + r.height - editor.height;
        }
        Keys.onPressed: event => {
            if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && (event.modifiers & Qt.ControlModifier)) {
                event.accepted = true;
                editor.sendWanted();
            }
        }

        Text {
            y: area.topPadding
            visible: area.text === ""
            text: qsTrId("mail.bodyEditor.writeYourMessage")
            textFormat: Text.PlainText
            font: area.font
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    EdgeScroll {}
}
