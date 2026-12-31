// The Settings app's Appearance section: light or dark, where the palette comes from, and the apps it recolors.
import QtQuick
import qs.control
import qs.services.state

// HANDOFF slice 8, hosted by the Settings app (Look, Appearance; the
// Wallpaper card's `appCog`, `isla-theme open`): the Appearance group and
// the recolor group, 80 and 120 ms after the page. Its head shows only
// on a card host, which no longer opens it.
ControlPage {
    id: page

    cardWidth: 640
    title: qsTrId("appearance.appearancePage.appearance")
    sub: qsTrId("appearance.appearancePage.lightOrDarkThePalette")
    glyph: Theme.glyph.themeLightDark
    sections: [view.keys.group("appearance", look.stops, 1, () => {}, (i, dir) => look.adjust(i, dir)), view.keys.group("recolor", recolor.stops, 2, i => recolor.activate(i))]

    AppearanceGroup {
        id: look

        shown: page.shown
        delay: 80
        focusIndex: page.view.keys.indexIn("appearance")
    }

    RecolorGroup {
        id: recolor

        shown: page.shown
        delay: 120
        focusIndex: page.view.keys.indexIn("recolor")
    }
}
