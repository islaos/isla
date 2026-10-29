// A plain text message body: selectable, links clickable (handed to the system), quoted lines faint.
import QtQuick
import qs.services.state
import "text-body.js" as Body

TextEdit {
    id: body

    required property string plain

    signal opened(string url)

    readOnly: true
    selectByMouse: true
    activeFocusOnPress: false
    wrapMode: TextEdit.Wrap
    textFormat: TextEdit.RichText
    text: Body.html(plain, String(Theme.inkFaint), String(Theme.accent))
    font.family: Theme.font
    font.pixelSize: Theme.fs(13.5)
    color: Theme.ink
    selectionColor: Theme.accent
    selectedTextColor: Theme.inkOnAccent
    renderType: Theme.textRendering
    onLinkActivated: link => body.opened(link)

    HoverHandler {
        cursorShape: body.hoveredLink !== "" ? Qt.PointingHandCursor : Qt.IBeamCursor
    }
}
