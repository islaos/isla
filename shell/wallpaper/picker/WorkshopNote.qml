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
            return ["steam", qsTr("Steam's libraries can't be listed"), qsTr("Isla's system helper is not running.")]; // i18n: not text
        if (source.error !== "")
            return ["steam", qsTr("Steam's libraries can't be read"), qsTr("Isla could not read libraryfolders.vdf. Open this page again to retry.")]; // i18n: not text
        if (!source.steam)
            return ["steam", qsTr("Steam isn't installed"), qsTr("Isla finds Wallpaper Engine's Workshop items in Steam's libraries. Browsing works already.")]; // i18n: not text
        if (!source.installed)
            return ["steam", qsTr("Wallpaper Engine isn't installed"), qsTr("Install it in Steam and never press Play: Isla plays its Workshop videos itself. Browsing works already.")]; // i18n: not text
        if (lost !== "")
            return ["harddisk", qsTr("The Workshop's library is unavailable"), Fill.fill(qsTr("Wallpaper Engine is installed on %1, which is not mounted. Mount it and its items show here."), [lost])]; // i18n: not text
        return ["steam", qsTr("No Workshop items yet"), qsTr("Find a video with Browse Workshop and press Get in Steam, then Subscribe there. It shows here once Steam has downloaded it.")]; // i18n: not text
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
            text: Fill.fill(qsTr("%1 is not mounted, so its Workshop items are missing"), [note.lost])
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }
}
