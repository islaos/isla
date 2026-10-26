pragma ComponentBehavior: Bound

// The Control center's Wallpaper and theme page, 640 wide: the wallpaper picker, then the Appearance group.
import QtQuick
import qs.appearance
import qs.control
import qs.control.parts
import qs.services.island
import qs.services.state
import qs.services.wallhaven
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
    // Super+Shift+W is bound to this page only with Isla's wallpaper on.
    sub: owner ? "Super+Shift+W" : "Isla's wallpaper is off"
    glyph: Theme.glyph.image
    trailing: Component {
        RoundButton {
            label: "Open in Settings"
            glyph: Theme.glyph.appCog
            onClicked: page.view.openSettings("appearance")
        }
    }
    sections: [
        view.keys.group("source", picker.canShade || picker.canPlay ? 1 : 0, 1, () => {}, (i, dir) => {
            picker.stepSource(dir);
            return true;
        }),
        view.keys.group("target", owner ? 1 : 0, 1, () => {}, (i, dir) => {
            picker.stepTarget(dir);
            return true;
        }),
        view.keys.group("find", 1, 1, () => picker.findField.focusInput()),
        view.keys.group("tiles", owner ? picker.count : 0, 3, i => picker.pick(i)),
        view.keys.group("play", picker.shading ? 3 : picker.moving ? 4 : 0, 1, i => picker.playback.press(i), (i, dir) => picker.playback.adjust(i, dir)),
        view.keys.group("buttons", picker.buttons.length, 4, i => picker.press(picker.buttons[i])),
        view.keys.group("appearance", look.stops, 1, () => {}, (i, dir) => look.adjust(i, dir))
    ]
    onShownChanged: if (shown)
        Wallpaper.refresh()

    // The keys again, at `section`'s stop `at` (the search hands them back).
    function backToKeys(section, at) {
        view.keys.on = true;
        view.keys.sectionName = section;
        view.keys.index = at;
        view.keys.forceActiveFocus();
    }

    WallpaperPicker {
        id: picker

        shown: page.shown
        delay: 80
        focusStop: {
            const keys = page.view.keys;
            if (keys.indexIn("source") >= 0)
                return "source";
            if (keys.indexIn("target") >= 0)
                return "target";
            if (keys.indexIn("find") >= 0)
                return "find";
            if (keys.indexIn("tiles") >= 0)
                return "tile:" + keys.indexIn("tiles");
            if (keys.indexIn("play") >= 0)
                return "play:" + keys.indexIn("play");
            return keys.indexIn("buttons") >= 0 ? "button:" + keys.indexIn("buttons") : "";
        }
        onFocusStopChanged: if (focusStop.startsWith("tile:"))
            reveal(Number(focusStop.slice(5)))
        // Wallhaven's Set as wallpaper aims at the monitors chosen here.
        // The Settings app has neither page: the app closes and the
        // Control center's page opens on the same island.
        onBrowse: name => {
            if (name === "wallhaven")
                Wallhaven.target = target;
            if (page.view.embedded) {
                page.view.leave();
                ControlCenter.open(page.view.deck, name);
            } else {
                page.view.go(name);
            }
        }

        Connections {
            target: picker.findField

            // The search's own stop; Tab and the arrows go on from there.
            function onLeave(dir) {
                page.backToKeys("find", 0);
            }
        }
    }

    AppearanceGroup {
        id: look

        shown: page.shown
        delay: 120
        focusIndex: page.view.keys.indexIn("appearance")
    }
}
