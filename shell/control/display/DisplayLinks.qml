// The Display page's last group: Wallpaper and theme, Turn off monitors with its key, and More settings into the Settings app's Displays.
import QtQuick
import qs.control
import qs.control.parts
import qs.services.display
import qs.services.palette
import qs.services.state
import qs.services.wallpaper

// HANDOFF "Slice 5" group 3. Wallpaper and theme opens the Control
// center's Wallpaper page (back returns here); its line names the
// wallpaper, and says the accent follows it when the palette comes from
// it. Turn off monitors closes the island and blanks every monitor; any
// key or pointer motion wakes them. More settings ("Resolution, scale,
// refresh rate, arrangement") opens the Settings app's Displays, which hosts this page
// with the arrangement and scale above it. Keyboard stops: the rows.
Group {
    id: group

    required property var view
    // The hub keys' focused stop, -1 for none.
    property int focusIndex: -1

    readonly property int stops: 2 + more.stops

    // "Recife", "Recife, accent from the wallpaper", or who draws it.
    readonly property string wallpaperLine: {
        if (!Wallpaper.enabled)
            return qsTrId("control.displayLinks.islasWallpaperIsOff");
        const path = Wallpaper.pathFor(Wallpaper.outputs[0] ?? "");
        const name = path.split("/").pop().replace(/\.[^.]+$/, "");
        const accent = ThemePalette.writer && ThemePalette.source === "wallpaper";
        return name === "" ? "" : accent ? qsTrId("control.displayLinks.accentFromTheWallpaper").arg(name) : name;
    }

    function activate(i) {
        if (i === 0)
            openWallpaper();
        else if (i === 1)
            monitorsOff();
        else
            more.clicked();
    }

    function openWallpaper() {
        view.go("wallpaper");
    }

    function monitorsOff() {
        view.leave();
        Screens.monitorsOff();
    }

    ListRow {
        glyph: Theme.glyph.palette
        title: qsTrId("control.displayLinks.wallpaperAndTheme")
        sub: group.wallpaperLine
        trail: Theme.glyph.chevronRight
        focused: group.focusIndex === 0
        onClicked: group.openWallpaper()
    }

    ListRow {
        glyph: Theme.glyph.monitorOff
        title: qsTrId("control.displayLinks.turnOffMonitors")
        sub: qsTrId("control.displayLinks.anyKeyOrTheMouse")
        focused: group.focusIndex === 1
        onClicked: group.monitorsOff()

        Keycap {
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            keys: IslaState.keyText("monitors-off")
        }
    }

    MoreRow {
        id: more

        view: group.view
        section: "displays"
        sub: qsTrId("control.displayLinks.resolutionScaleRefreshRateArrangement")
        focused: group.focusIndex === 2
    }
}
