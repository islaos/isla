// The Wallhaven page's footer: the count of results at the left, Download and Set as wallpaper at the right.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.services.wallhaven
import qs.ui

Reveal {
    id: foot

    required property var page

    width: parent.width
    height: 36
    shown: foot.page.shown
    delay: 160
    fromScale: 0.96

    Text {
        x: 4
        anchors.verticalCenter: parent.verticalCenter
        width: buttons.x - 12 - x
        elide: Text.ElideRight
        visible: Wallhaven.total > 0
        text: Wallhaven.total === 1 ? "1 wallpaper" : Wallhaven.total + " wallpapers"
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.weight: Font.Bold
        font.features: {
            "tnum": 1
        }
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    Row {
        id: buttons

        anchors.right: parent.right
        spacing: 8

        PillButton {
            text: "Download"
            glyph: Theme.glyph.download
            available: foot.page.canAct
            focused: foot.page.view.keys.indexIn("buttons") === 0
            onClicked: foot.page.act(false)
        }
        PillButton {
            text: "Set as wallpaper"
            primary: true
            available: foot.page.canAct
            focused: foot.page.view.keys.indexIn("buttons") === 1
            onClicked: foot.page.act(true)
        }
    }
}
