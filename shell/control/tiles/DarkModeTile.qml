// The Dark mode tile: light or dark, the island's and, while Isla owns the palette, the system's; its chevron opens the Appearance page.
import QtQuick
import qs.services.palette
import qs.services.state

// A click picks the other mode outright (leaving Automatic), as the
// Appearance row does (ThemePalette.pickAppearance: GTK and the apps follow
// while Isla writes the palette). The chevron opens the Appearance page.
TileDef {
    key: "dark"
    title: "Dark mode"
    on: Theme.dark
    glyph: Theme.glyph.themeLightDark
    state: on ? "On" : "Off"
    detailLabel: "Appearance"

    function toggle() {
        ThemePalette.pickAppearance(Theme.dark ? "light" : "dark");
    }

    function detail(view) {
        view.go("appearance");
    }
}
