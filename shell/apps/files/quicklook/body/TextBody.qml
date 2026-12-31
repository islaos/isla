pragma ComponentBehavior: Bound
// Quick Look's body for text and code: readText's answer, selectable, with a note when cut short.
import QtQuick
import qs.apps.files
import qs.apps.files.picker
import qs.services.state
import qs.ui.scroll

Item {
    id: textBody

    required property var file
    required property string meta
    // readText's answer: path, text, truncated, binary, error.
    required property var answer

    readonly property bool loaded: answer.path === file.path
    readonly property bool scrollable: flick.contentHeight > flick.height
    readonly property string selectedText: edit.selectedText
    readonly property bool code: file.kind === "code"

    function scroll(direction) {
        const max = Math.max(0, flick.contentHeight - flick.height);
        flick.contentY = Math.max(0, Math.min(max, flick.contentY + direction * flick.height * 0.9));
    }

    Flickable {
        id: flick

        anchors.fill: parent
        visible: textBody.loaded && !textBody.answer.binary && textBody.answer.error === ""
        contentWidth: Math.max(width, edit.implicitWidth + 40)
        contentHeight: edit.implicitHeight + notice.height + 36
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        TextEdit {
            id: edit

            x: 20
            y: 16
            width: textBody.code ? implicitWidth : flick.width - 40
            text: textBody.loaded ? textBody.answer.text : ""
            textFormat: TextEdit.PlainText
            wrapMode: textBody.code ? TextEdit.NoWrap : TextEdit.WrapAtWordBoundaryOrAnywhere
            readOnly: true
            selectByMouse: true
            // Focus stays with Quick Look, so the arrows keep
            // walking files; Ctrl+C copies the selection anyway.
            activeFocusOnPress: false
            persistentSelection: true
            font.family: "JetBrainsMono Nerd Font Propo" // i18n: not text
            font.pixelSize: Theme.fs(13)
            color: Theme.ink
            selectionColor: Theme.accentTint2
            selectedTextColor: Theme.ink
            renderType: Theme.textRendering
        }

        Text {
            id: notice

            x: 20
            y: edit.y + edit.implicitHeight + 12
            visible: textBody.answer.truncated === true
            height: visible ? implicitHeight : 0
            // No app opens a Drive file, so it only says how much shows.
            text: (String(textBody.file.path).startsWith("drive:") ? qsTrId("files.textBody.showingTheFirst") : qsTrId("files.textBody.showingTheFirstOpenThe")).arg(Files.formatSize(textBody.answer.text.length))
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }

        EdgeScroll {}
    }

    PickSpinner {
        anchors.centerIn: parent
        visible: !textBody.loaded
        size: 22
    }

    Loader {
        anchors.fill: parent
        active: textBody.loaded && (textBody.answer.binary || textBody.answer.error !== "")

        sourceComponent: GlyphCard {
            file: textBody.file
            meta: textBody.meta
            note: textBody.answer.error !== "" ? textBody.answer.error : qsTrId("files.textBody.thisFileIsNotText")
        }
    }
}
