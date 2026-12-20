// The head of ConnectSheet: Google's glyph, a title and a line for the current phase.
import QtQuick
import qs.services.state
import qs.apps.files
import qs.apps.files.drive
import qs.ui
import "connect-words.js" as Words

SheetHead {
    id: head

    property string phase: "name"
    property bool again: false
    // The account's name as typed.
    property string name: ""

    glyph: FileIcons.google
    tint: Theme.accent
    danger: head.phase === "failed"
    title: Words.title(head.phase, head.name)
    sub: Words.sub(head.phase, head.again, head.name)
}
