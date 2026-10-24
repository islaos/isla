// The Control center's Appearance page, 640 wide: light or dark, where the palette comes from, and the apps it recolors.
import QtQuick
import qs.control
import qs.services.state

// HANDOFF slice 8 on a Control center page (the Dark mode tile's chevron,
// `isla-theme open`): the head ("Appearance", back to the front or the
// panel), the Appearance group and the recolor group, 80 and 120 ms after
// the page. Stands in for the Settings app's Appearance section (slice
// 15), which hosts the same two groups.
ControlPage {
    id: page

    cardWidth: 640
    title: "Appearance"
    sub: "Light or dark, the palette, the apps it recolors"
    glyph: Theme.glyph.themeLightDark
    sections: [
        view.keys.group("appearance", look.stops, 1, () => {}, (i, dir) => look.adjust(i, dir)),
        view.keys.group("recolor", recolor.stops, 2, i => recolor.activate(i))
    ]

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
