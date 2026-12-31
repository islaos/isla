// The Workshop page's footer: the wallpaper count at the left, Get in Steam at the right.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.services.workshop
import qs.ui

Item {
    id: foot

    property bool canGet: false
    property bool focused: false

    signal getRequested

    Text {
        x: 4
        anchors.verticalCenter: parent.verticalCenter
        width: getButton.x - 12 - x
        elide: Text.ElideRight
        visible: Workshop.total > 0
        text: qsTrId("workshop.workshopFoot.nWallpaperS", Workshop.total)
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.weight: Font.Bold
        font.features: {
            "tnum": 1
        }
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    PillButton {
        id: getButton

        anchors.right: parent.right
        text: qsTrId("workshop.workshopFoot.getInSteam")
        glyph: Theme.glyph.steam
        primary: true
        available: foot.canGet
        focused: foot.focused
        onClicked: foot.getRequested()
    }
}
