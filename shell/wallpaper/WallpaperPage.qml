pragma ComponentBehavior: Bound

// The Control center's Wallpaper and theme page, 640 wide: the wallpaper picker, then the Appearance group.
import QtQuick
import qs.appearance
import qs.control
import qs.control.parts
import qs.services.state
import qs.services.wallpaper

// HANDOFF "Slice 9" (Super+Shift+W, the Display page's row): the head
// ("Wallpaper and theme", back to the page under it), its trailing
// `appCog` opening the Settings app's Appearance; the picker, then slice
// 8's Appearance group. The Settings app hosts this page as its
// Wallpaper, without the head. The folder is listed again each time the
// page shows, so a folder made since appears.
ControlPage {
    id: page

    readonly property bool owner: Wallpaper.enabled

    cardWidth: 640
    title: "Wallpaper and theme"
    // Super+Shift+W is Noctalia's panel while Noctalia draws the wallpaper.
    sub: owner ? "Super+Shift+W" : "Noctalia draws the wallpaper"
    glyph: Theme.glyph.image
    trailing: Component {
        RoundButton {
            label: "Open in Settings"
            glyph: Theme.glyph.appCog
            onClicked: page.view.openSettings("appearance")
        }
    }
    sections: [
        view.keys.group("target", owner ? 1 : 0, 1, () => {}, (i, dir) => {
            picker.stepTarget(dir);
            return true;
        }),
        view.keys.group("tiles", owner ? Wallpaper.images.length : 0, 3, i => Wallpaper.set(Wallpaper.images[i].path, picker.target)),
        view.keys.group("buttons", owner && Wallpaper.images.length > 0 ? 3 : 0, 3, i => picker.press(i)),
        view.keys.group("appearance", look.stops, 1, () => {}, (i, dir) => look.adjust(i, dir))
    ]
    onShownChanged: if (shown)
        Wallpaper.refresh()

    WallpaperPicker {
        id: picker

        shown: page.shown
        delay: 80
        focusStop: {
            const keys = page.view.keys;
            if (keys.indexIn("target") >= 0)
                return "target";
            if (keys.indexIn("tiles") >= 0)
                return "tile:" + keys.indexIn("tiles");
            return keys.indexIn("buttons") >= 0 ? "button:" + keys.indexIn("buttons") : "";
        }
        onFocusStopChanged: if (focusStop.startsWith("tile:"))
            reveal(Number(focusStop.slice(5)))
    }

    AppearanceGroup {
        id: look

        shown: page.shown
        delay: 120
        focusIndex: page.view.keys.indexIn("appearance")
    }
}
