// The scratchpad's text area: plain text 14 px at line height 1.6 on the raised surface, radius 22, padding 16, scrolling past its height; every change goes to Notes.
import QtQuick
import qs.glances.notes.spacing
import qs.services.notes
import qs.services.state
import qs.ui.scroll

// HANDOFF "Beyond Noctalia", Scratchpad. A plain TextEdit, so what is
// typed or pasted is what the file holds, byte for byte (tabs, leading
// spaces, <, > and &, empty lines, a trailing newline). Its line height
// (1.6) is set on the document's blocks by Isla.Text's LineHeight
// (spacing/), never in the text; without that module the font's own
// spacing stays. Read only until Notes has read the file, so no key lands
// on a note that is not there yet; the cursor goes to the end once it is.
// Every change to the document's raw text (Isla.Text's DocumentText) goes
// to Notes: keys, input method commits (dead keys, compose), middle click
// paste, drops. `text` also changes for a line height applied to the
// blocks, which leaves the raw text as it was, so a note that is only
// opened is never rewritten; the raw text also keeps NBSP and U+2028,
// which `text` folds. CRLF still becomes LF.
// A 2 px accent ring while it has the keyboard (the concept's :focus), a
// danger one while Notes says something went wrong.
Rectangle {
    id: box

    // The card wants the keyboard here once the note is read.
    property bool wantsFocus: false
    // Isla.Text's DocumentText on the editor's document, or null without
    // the module (then TextEdit's own `text`, which folds NBSP and U+2028).
    property var raw: null
    // The raw text as last taken or saved: a change is saved only when the
    // raw text leaves it.
    property string taken: ""

    // Setting `text` fires textChanged inside the assignment: `filling`
    // keeps that one from counting, then `taken` is what the document
    // made of the note (CRLF split into blocks, so its raw text is LF).
    property bool filling: false

    function take() {
        filling = true;
        edit.text = Notes.text;
        taken = current();
        filling = false;
    }

    // What the user's edit leaves in the editor, as Notes saves it.
    function current(): string {
        return raw ? raw.text() : edit.text;
    }

    function focusEnd() {
        wantsFocus = true;
        if (!Notes.ready)
            return;
        edit.forceActiveFocus();
        edit.cursorPosition = edit.length;
    }

    radius: 22
    color: Theme.raised
    border.width: Notes.error !== "" || edit.activeFocus ? 2 : 0
    border.color: Notes.error !== "" ? Theme.danger : Theme.accent
    // The raw reader first, so `taken` is the raw text from the start.
    Component.onCompleted: {
        raw = LineSpacing.attach(box, edit);
        take();
    }

    Connections {
        target: Notes

        // Only while the editor is not focused (Notes holds the rest back).
        function onReloaded() {
            box.take();
        }

        function onReadyChanged() {
            if (!Notes.ready)
                return;
            box.take();
            if (box.wantsFocus)
                box.focusEnd();
        }
    }

    Flickable {
        id: flick

        x: 16
        y: 16
        width: parent.width - 32
        height: parent.height - 32
        contentHeight: edit.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        TextEdit {
            id: edit

            width: flick.width
            // At least the visible area, so a click below the last line
            // (a middle click's paste, a drop) reaches the text, not only
            // the box around it.
            height: Math.max(implicitHeight, flick.height)
            textFormat: TextEdit.PlainText
            wrapMode: TextEdit.Wrap
            readOnly: !Notes.ready
            selectByMouse: true
            tabStopDistance: 4 * spaceWidth.advanceWidth
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            color: Theme.ink
            selectionColor: Theme.accent
            selectedTextColor: Theme.inkOnAccent
            renderType: Theme.textRendering
            Accessible.name: qsTrId("glances.noteEditor.scratchpad")
            onTextChanged: {
                const v = box.current();
                if (box.filling || v === box.taken)
                    return;
                box.taken = v;
                Notes.edit(v);
            }
            onActiveFocusChanged: Notes.setEditing(activeFocus)
            onCursorRectangleChanged: {
                if (cursorRectangle.y + cursorRectangle.height > flick.contentY + flick.height)
                    flick.contentY = cursorRectangle.y + cursorRectangle.height - flick.height;
                else if (cursorRectangle.y < flick.contentY)
                    flick.contentY = cursorRectangle.y;
            }

            TextMetrics {
                id: spaceWidth

                font: edit.font
                text: " "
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
