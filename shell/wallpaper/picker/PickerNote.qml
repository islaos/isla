// The picker's note under the grid: why nothing is shown (Isla's wallpaper off, no search match, an empty folder), or nothing.
import QtQuick
import qs.services.state
import qs.services.wallpaper
import "../../services/i18n/fill.js" as Fill

Text {
    required property var picker

    x: 12
    width: parent.width - 24
    visible: text !== ""
    topPadding: 8
    wrapMode: Text.WordWrap
    lineHeight: 1.5
    textFormat: Text.PlainText
    text: !picker.owner ? qsTr("Isla's wallpaper is off, so a pick changes nothing. Turn it on with modules.isla.wallpaper.enable.") : picker.all.length > 0 && picker.count === 0 ? Fill.fill(qsTr("Nothing here matches “%1”."), [picker.query]) : picker.workshop || picker.shading || picker.all.length > 0 ? "" : picker.playingVideos ? Fill.fill(qsTr("Put videos (mp4, webm, mkv) in %1 to choose them here."), [Wallpaper.dirLabel]) : Fill.fill(qsTr("Put images in %1 to choose them here."), [Wallpaper.dirLabel])
    font.family: Theme.font
    font.pixelSize: Theme.fs(13)
    color: Theme.inkDim
    renderType: Theme.textRendering
}
