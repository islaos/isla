// The Dark mode tile: the island's appearance, light or dark (Island settings' Appearance); its chevron opens Island settings.
import QtQuick
import qs.services.state

// A click picks the other mode outright (leaving Automatic), as Island
// settings' Appearance row does. Until the Wallpaper and theme card
// (slice 9), the chevron opens Island settings, where Appearance lives.
TileDef {
    key: "dark"
    title: "Dark mode"
    on: Theme.dark
    glyph: Theme.glyph.themeLightDark
    state: on ? "On" : "Off"
    detailLabel: "Island settings"

    function toggle() {
        IslaState.setIslandPref("appearance", Theme.dark ? "light" : "dark");
    }

    // From the Control center, so the settings' back returns here.
    function detail(view) {
        const d = view.deck;
        d.hub.run(() => d.openScreen("settings"), "control");
    }
}
