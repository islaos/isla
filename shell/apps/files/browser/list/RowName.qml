// The name of a list row, middle elided, blurred in demo mode outside the demo folder.
import QtQuick
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state

Text {
    required property var folder
    required property var entry
    required property bool selected
    required property bool renaming
    required property bool dropHot

    anchors.verticalCenter: parent.verticalCenter
    visible: !renaming
    text: folder.displayName(entry)
    elide: Text.ElideMiddle
    font.family: Theme.font
    font.pixelSize: Theme.fs(14)
    color: dropHot ? Theme.inkOnAccent : (entry.hidden && !selected ? Theme.inkDim : Theme.ink)
    renderType: Theme.textRendering
    // Demo mode: a trashed item counts where it came from.
    layer.enabled: !Demo.reveals(entry.origin || entry.path)
    layer.effect: DemoBlur {}
}
