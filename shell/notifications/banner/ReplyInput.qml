// The reply composer's text area: wrapping plain text that scrolls to keep the caret in view, with a placeholder.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.scroll

// Enter submits, Shift+Enter breaks the line, Esc cancels. `k` is the
// banner's size multiplier.
Flickable {
    id: scroller

    property alias text: input.text
    property alias font: input.font
    readonly property alias focused: input.activeFocus
    property bool readOnly: false
    property string placeholder: ""
    property real k: 1

    signal edited
    signal submitted
    signal cancelled

    function focusInput() {
        input.forceActiveFocus();
    }

    contentWidth: width
    contentHeight: input.contentHeight
    boundsBehavior: Flickable.StopAtBounds
    clip: true

    TextEdit {
        id: input

        width: scroller.width
        wrapMode: TextEdit.Wrap
        textFormat: TextEdit.PlainText
        readOnly: scroller.readOnly
        font.family: Theme.font
        font.pixelSize: Theme.fs(13 * scroller.k)
        color: Theme.ink
        selectionColor: Theme.accentTint2
        selectedTextColor: Theme.ink
        cursorDelegate: Rectangle {
            width: 2
            radius: 1
            color: Theme.accent
        }
        Accessible.name: scroller.placeholder

        onTextChanged: scroller.edited()
        // Keeps the caret in view once the text outgrows its room.
        onCursorRectangleChanged: {
            const r = cursorRectangle;
            if (r.y < scroller.contentY)
                scroller.contentY = r.y;
            else if (r.y + r.height > scroller.contentY + scroller.height)
                scroller.contentY = r.y + r.height - scroller.height;
        }

        Keys.onPressed: event => {
            const enter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter;
            if (event.key === Qt.Key_Escape)
                scroller.cancelled();
            else if (enter && !(event.modifiers & Qt.ShiftModifier))
                scroller.submitted();
            else
                return;
            event.accepted = true;
        }

        Text {
            visible: input.text === ""
            text: scroller.placeholder
            font: input.font
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    EdgeScroll {}
}
