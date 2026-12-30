pragma ComponentBehavior: Bound

// A section header row of the browser list: title, a side note or the sort control, and the A to Z loading bar.
import QtQuick
import qs.apps.spotify.browse.results.kit
import qs.ui
import qs.services.state
import "../../service/rows/words.js" as Words

Item {
    id: header

    required property var info
    required property ResultList list

    readonly property SortButton control: sort.item as SortButton

    Text {
        x: 8
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 7
        width: parent.width - x - (side.visible ? side.implicitWidth + 32 : 20) - (header.control ? header.control.width + 8 : 0)
        elide: Text.ElideRight
        text: Words.of(header.info, "title") // i18n: not text
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.weight: Font.Bold
        height: 16
        verticalAlignment: Text.AlignVCenter
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
    Text {
        id: side

        anchors.right: parent.right
        anchors.rightMargin: 20
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 7
        visible: text !== "" && !sort.active
        text: Words.of(header.info, "side") // i18n: not text
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        height: 16
        verticalAlignment: Text.AlignVCenter
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
    Loader {
        id: sort

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 3
        active: header.info.sortable === true && header.list.sortComponent !== null
        sourceComponent: header.list.sortComponent
    }
    // While A to Z fetches the whole list: a 4 px bar over the
    // first row's top margin, so nothing moves when it leaves.
    Rectangle {
        x: 8
        y: parent.height
        width: parent.width - 16
        height: 4
        radius: 2
        color: Theme.fill
        visible: header.control !== null && header.control.sorting

        Rectangle {
            width: header.control && header.control.total > 0 ? Math.round(parent.width * header.control.loaded / header.control.total) : 0
            height: parent.height
            radius: 2
            color: Theme.accent
        }
    }
}
