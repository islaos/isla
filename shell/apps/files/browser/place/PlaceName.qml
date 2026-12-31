// A place row's name, with how full a drive is under it.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.state
import "../../../../services/i18n/fill.js" as Fill

Column {
    id: name

    required property var place
    property bool current: false
    property bool dropHot: false
    property bool signedOut: false
    property bool dimmed: false
    property bool veiled: false
    property bool showsSpace: false

    Text {
        width: parent.width
        text: name.place.name
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(14)
        font.weight: name.current ? Font.Medium : Font.Normal
        color: name.dropHot ? Theme.inkOnAccent : (name.signedOut ? Theme.inkDim : (name.dimmed ? Theme.inkFaint : Theme.ink))
        renderType: Theme.textRendering
        layer.enabled: name.veiled
        layer.effect: DemoBlur {}
    }
    Text {
        width: parent.width
        visible: name.showsSpace
        text: name.showsSpace ? Fill.fill(qsTrId("files.placeName.freeOf"), [Files.formatSize(name.place.free), Files.formatSize(name.place.total)]) : ""
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(11)
        color: name.dropHot ? Theme.inkOnAccent : Theme.inkFaint
        renderType: Theme.textRendering
    }
}
