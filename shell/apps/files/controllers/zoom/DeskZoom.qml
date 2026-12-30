// The size of the list's previews: whether the folder has any, the row height they get, and the steps through it.
import QtQuick
import qs.services.state
import "row-size.js" as RowSize

// Rows grow only where the core can make a thumbnail (pictures, videos and
// PDFs on this computer); any other folder keeps the compact rows.
QtObject {
    id: zoom

    required property var folder
    // The list is what is on screen.
    required property bool listing

    readonly property bool previews: !folder.isDrive && !folder.isPacked && folder.entries.some(RowSize.hasPreview)
    readonly property int rowHeight: previews ? IslaState.filesRowHeight : RowSize.compact
    // What a step can do now.
    readonly property bool available: listing && previews
    readonly property bool canGrow: available && rowHeight < RowSize.largest
    readonly property bool canShrink: available && rowHeight > RowSize.compact

    // The rows Page Up and Page Down move by in a view `height` high: 8, or
    // what fits of taller list rows.
    function pageRows(height) {
        return available ? Math.max(1, Math.min(8, Math.floor(height / rowHeight))) : 8;
    }

    // `way` is "in", "out" or "reset".
    function step(way) {
        if (available)
            IslaState.setFilesPref("filesRowHeight", RowSize.stepped(rowHeight, way));
    }
}
