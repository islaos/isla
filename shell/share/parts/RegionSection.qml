// The share picker's region row: its label and the "Select a region" row.
import QtQuick
import qs.ui
import qs.services.state

Item {
    id: section

    property bool shown: false
    property bool selected: false

    signal picked
    signal shared

    SectionLabel {
        shown: section.shown
        delay: 180
        y: -height - 8
        text: qsTrId("share.regionSection.region")
    }

    Reveal {
        shown: section.shown
        delay: 200
        x: 20
        width: 357
        height: 44
        fromScale: 0.97

        WindowRow {
            width: parent.width
            glyph: Theme.glyph.selectionDrag
            title: qsTrId("share.regionSection.selectARegion")
            detail: qsTrId("share.regionSection.dragOverAnyScreen")
            selected: section.selected
            onPicked: section.picked()
            onShared: section.shared()
        }
    }
}
