// A countdown warning row: the app's icon and "{App} has unsaved changes in {file}" on the raised surface.
import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.services.desktop
import qs.services.state
import "../services/power/unsaved.js" as Unsaved
import "../services/i18n/fill.js" as Sentence

// HANDOFF "Slice 4": radius 16, `raised`, padding 12 16 12 12, the app
// icon 24, 12 to the text, 13 px with the app's name bold. The app is
// named from its window class as the share picker names it: the desktop
// entry, else the class's last reverse-DNS word. Window titles are the
// apps' own words: escaped before they reach the styled text.
Rectangle {
    id: row

    // The window's class and the file its title names.
    property string cls
    property string file

    readonly property var entry: cls ? DesktopEntries.heuristicLookup(cls) : null
    readonly property string word: cls.substring(cls.lastIndexOf(".") + 1)
    readonly property string app: entry ? entry.name : word.charAt(0).toUpperCase() + word.slice(1)
    readonly property string icon: {
        const path = name => name ? Quickshell.iconPath(name, true) : "";
        return path(entry ? entry.icon : "") || path(cls) || path(word.toLowerCase()) || AppIcons.lookup([cls, word]);
    }

    implicitHeight: Math.max(24, label.implicitHeight) + 24
    radius: 16
    color: Theme.raised

    IconImage {
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        implicitSize: 24
        source: row.icon
        visible: row.icon !== ""
    }

    Text {
        id: label

        x: 12 + 24 + 12
        anchors.verticalCenter: parent.verticalCenter
        width: row.width - x - 16
        wrapMode: Text.Wrap
        maximumLineCount: 2
        elide: Text.ElideRight
        textFormat: Text.StyledText
        text: Sentence.fill(qsTrId("session.unsavedRow.bBHasUnsavedChanges"), [Unsaved.escape(row.app), Unsaved.escape(row.file)])
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.ink
        renderType: Theme.textRendering
    }
}
