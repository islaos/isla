// Empty and error states for a browser page: say what happened and what to do.
import QtQuick
import qs.services.state
import "empty-copy.js" as EmptyCopy

Column {
    id: empty

    property var page: null
    property string error: ""
    // Bumped when the page object changes in place; the copy re-reads it then.
    property int revision: 0
    property string query: ""

    spacing: 4

    Text {
        width: parent.width
        wrapMode: Text.WordWrap
        text: EmptyCopy.title(empty.error !== "" || empty.revision >= 0 ? empty.page : null, empty.query)
        font.family: Theme.font
        font.pixelSize: 14
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Text.NativeRendering
    }
    Text {
        width: parent.width
        wrapMode: Text.WordWrap
        lineHeight: 1.15
        text: EmptyCopy.hint(empty.error !== "" || empty.revision >= 0 ? empty.page : null)
        font.family: Theme.font
        font.pixelSize: 13
        color: Theme.inkDim
        renderType: Text.NativeRendering
    }
}
