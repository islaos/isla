// The Workshop source's word when its grid cannot say it: Wallpaper Engine not installed, no items yet, its library not mounted (in the grid's place, or a line over the grid when other items show), or the libraries unreadable.
import QtQuick
import qs.services.state
import qs.services.workshop
import qs.ui
import "../../services/i18n/fill.js" as Fill

// review/animated-wallpaper/ui-2: an empty state is the `raised` box,
// radius 22, the glyph 28 dim at its left, a 14 bold title and a 13 dim
// line; a notice is one 12 dim line on the `fill`, radius 14, with the
// `harddisk` glyph. The library's path comes from Steam's own file:
// plain text.
Item {
    id: note

    readonly property var source: WorkshopSource
    readonly property string lost: source.unavailable.length > 0 ? source.unavailable[0] : ""
    // [glyph name, title, line], or null when the grid speaks: items
    // already downloaded show even if Wallpaper Engine went since.
    readonly property var empty: {
        if (!source.loaded || source.items.length > 0)
            return null;
        if (source.error === "helper")
            return ["steam", qsTrId("wallpaper.workshopNote.steamsLibrariesCantBeListed"), qsTrId("wallpaper.workshopNote.islasSystemHelperIsNot")]; // i18n: not text
        if (source.error !== "")
            return ["steam", qsTrId("wallpaper.workshopNote.steamsLibrariesCantBeRead"), qsTrId("wallpaper.workshopNote.islaCouldNotReadLibraryfolders")]; // i18n: not text
        if (!source.steam)
            return ["steam", qsTrId("wallpaper.workshopNote.steamIsntInstalled"), qsTrId("wallpaper.workshopNote.islaFindsWallpaperEnginesWorkshop")]; // i18n: not text
        if (!source.installed)
            return ["steam", qsTrId("wallpaper.workshopNote.wallpaperEngineIsntInstalled"), qsTrId("wallpaper.workshopNote.installItInSteamAnd")]; // i18n: not text
        if (lost !== "")
            return ["harddisk", qsTrId("wallpaper.workshopNote.theWorkshopsLibraryIsUnavailable"), Fill.fill(qsTrId("wallpaper.workshopNote.wallpaperEngineIsInstalledOn"), [lost])]; // i18n: not text
        return ["steam", qsTrId("wallpaper.workshopNote.noWorkshopItemsYet"), qsTrId("wallpaper.workshopNote.findAVideoWithBrowse")]; // i18n: not text
    }
    readonly property bool notice: empty === null && lost !== ""

    width: parent ? parent.width : 0
    height: empty !== null ? box.height : notice ? line.height : 0
    visible: height > 0

    Rectangle {
        id: box

        width: parent.width
        height: Math.max(words.implicitHeight, 32) + 40
        radius: 22
        color: Theme.raised
        visible: note.empty !== null

        Glyph {
            x: 24
            y: 20
            size: 28
            color: Theme.inkDim
            text: note.empty ? Theme.glyph[note.empty[0]] : ""
        }

        Column {
            id: words

            x: 72
            y: 20
            width: parent.width - x - 24
            spacing: 4

            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: note.empty ? note.empty[1] : ""
                font.family: Theme.font
                font.pixelSize: Theme.fs(14)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                lineHeight: 1.3
                textFormat: Text.PlainText
                text: note.empty ? note.empty[2] : ""
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }
    }

    Rectangle {
        id: line

        width: parent.width
        height: 36
        radius: 14
        color: Theme.fill
        visible: note.notice

        Glyph {
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            size: 15
            color: Theme.inkDim
            text: Theme.glyph.harddisk
        }

        Text {
            x: 36
            width: parent.width - x - 12
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideMiddle
            textFormat: Text.PlainText
            text: Fill.fill(qsTrId("wallpaper.workshopNote.isNotMountedSoIts"), [note.lost])
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }
}
