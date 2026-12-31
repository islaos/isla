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
    text: !picker.owner ? qsTrId("wallpaper.pickerNote.islasWallpaperIsOffSo") : picker.all.length > 0 && picker.count === 0 ? Fill.fill(qsTrId("wallpaper.pickerNote.nothingHereMatches"), [picker.query]) : picker.workshop || picker.shading || picker.all.length > 0 ? "" : picker.playingVideos ? Fill.fill(qsTrId("wallpaper.pickerNote.putVideosMp4WebmMkv"), [Wallpaper.dirLabel]) : Fill.fill(qsTrId("wallpaper.pickerNote.putImagesInToChoose"), [Wallpaper.dirLabel])
    font.family: Theme.font
    font.pixelSize: Theme.fs(13)
    color: Theme.inkDim
    renderType: Theme.textRendering
}
