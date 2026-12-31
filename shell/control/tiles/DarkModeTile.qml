// The Dark mode tile: light or dark, the island's and, while Isla owns the palette, the system's; its chevron opens Wallpaper and theme.
import QtQuick
import qs.services.palette
import qs.services.state

// A click picks the other mode outright (leaving Automatic), as the
// Appearance row does (ThemePalette.pickAppearance: GTK and the apps follow
// while Isla writes the palette). The chevron opens the Wallpaper and theme
// page (HANDOFF's tile table), whose settings button reaches Appearance.
TileDef {
    key: "dark"
    title: qsTrId("control.darkModeTile.darkMode")
    on: Theme.dark
    glyph: Theme.glyph.themeLightDark
    state: on ? qsTrId("control.darkModeTile.on") : qsTrId("control.darkModeTile.off")
    detailLabel: qsTrId("control.darkModeTile.wallpaperAndTheme")
    settingsSection: "appearance"

    function toggle() {
        ThemePalette.pickAppearance(Theme.dark ? "light" : "dark");
    }

    function detail(view) {
        view.go("wallpaper");
    }
}
