// The Display page's last group: Wallpaper and theme, and Turn off monitors with its key.
import QtQuick
import qs.control.parts
import qs.services.display
import qs.services.state

// HANDOFF "Slice 5" group 3. Wallpaper and theme opens Island settings
// (Appearance) until the Wallpaper and theme card lands (slice 9):
// openWallpaper() is the one place that changes, and the row gets the
// wallpaper's name as its line then. Turn off monitors closes the island
// and blanks every monitor; any key or pointer motion wakes them. More
// settings ("Scale, refresh rate, arrangement") joins with the
// Settings app (slice 15). Keyboard stops: the two rows.
Group {
    id: group

    required property var view
    // The hub keys' focused stop, -1 for none.
    property int focusIndex: -1

    readonly property int stops: 2

    function activate(i) {
        if (i === 0)
            openWallpaper();
        else
            monitorsOff();
    }

    // From the Control center, so the settings' back returns here.
    function openWallpaper() {
        const d = view.deck;
        d.hub.run(() => d.openScreen("settings"), "control");
    }

    function monitorsOff() {
        view.deck.close("action");
        Screens.monitorsOff();
    }

    ListRow {
        glyph: Theme.glyph.image
        title: "Wallpaper and theme"
        trail: Theme.glyph.chevronRight
        focused: group.focusIndex === 0
        onClicked: group.openWallpaper()
    }

    ListRow {
        glyph: Theme.glyph.monitorOff
        title: "Turn off monitors"
        sub: "Any key or the mouse wakes them"
        focused: group.focusIndex === 1
        onClicked: group.monitorsOff()

        Keycap {
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            keys: "Super+Shift+O"
        }
    }
}
