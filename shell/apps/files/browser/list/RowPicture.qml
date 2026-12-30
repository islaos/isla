// The picture at the start of a list row: a preview in a folder that has any, else the kind's glyph.
import QtQuick
import qs.apps.files.widgets
import "../../controllers/zoom/row-size.js" as RowSize

FileThumb {
    // The FileList (the preview's box) and its DeskZoom.
    required property var view
    readonly property var zoom: view.desk.zoom

    x: 12
    anchors.verticalCenter: parent.verticalCenter
    width: view.previewBox.w
    height: view.previewBox.h
    // x-large at every row height: a zoom never waits for another one.
    size: "x-large"
    radius: Math.min(10, height / 6)
    glyphSize: RowSize.glyph(zoom.rowHeight)
    glyphOnly: !zoom.previews
    whole: true
    tile: false
}
