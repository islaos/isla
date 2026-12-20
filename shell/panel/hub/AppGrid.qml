pragma ComponentBehavior: Bound

// The hub's apps (IslaState.hubAppList) on a raised pill: round icon buttons with a count badge and a running dot, wrapping to a new row when full.
import QtQuick
import qs.panel.hub.dock
import qs.services.island
import qs.services.state
import qs.ui

// Round, icon-only buttons drawing the Isla theme's white glyphs, tinted
// ink: a count badge on any app with something waiting, a dot under one
// running in the background. As many per row as the width holds (9 at
// the panel's 396), the next ones on a new row; the list drives it, so a
// new IslaApp shows up here and in the launcher. A tooltip names the
// hovered app and its keybind, so the shortcut is learned on the way. A
// right click on a web app running in the background asks the panel for
// its menu (Reload, Quit).
Item {
    id: dock

    // Output the buttons open their view on.
    property string screenName
    // The app the hub's keyboard focus is on, -1 for none.
    property int focusIndex: -1

    // A right click on an app's button: `app` (IslaApp) and the button,
    // for the panel's menu to open under.
    signal menuRequested(QtObject app, Item button)

    // The apps with a button here (IslaApp.inHub).
    readonly property var shown: IslaState.hubAppList
    readonly property int count: shown.length
    readonly property int inset: 4
    readonly property int diameter: 32
    readonly property int spacing: 8
    readonly property int cols: Math.max(1, Math.floor((width - 2 * inset + spacing) / (diameter + spacing)))
    readonly property int rows: Math.max(1, Math.ceil(count / cols))

    implicitHeight: rows * diameter + (rows - 1) * spacing + 2 * inset

    function activate(i) {
        const app = shown[i];
        if (!app)
            return;
        Flight.mark(app, "hub", buttons.itemAt(i), screenName);
        app.openRequested(screenName);
    }

    Rectangle {
        anchors.fill: parent
        radius: Math.min(height / 2, 20)
        color: Theme.raised
    }

    Grid {
        x: dock.inset
        y: dock.inset
        columns: dock.cols
        spacing: dock.spacing

        Repeater {
            id: buttons

            model: dock.shown

            delegate: AppButton {
                diameter: dock.diameter
                focused: dock.focusIndex === index
                onHoveredChanged: tips.track(this, hovered)
                onOpened: dock.activate(index)
                onMenuRequested: (app, item) => {
                    tips.hide();
                    dock.menuRequested(app, item);
                }
            }
        }
    }

    HoverTip {
        id: tips
    }
}
