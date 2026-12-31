pragma ComponentBehavior: Bound

// The screen share picker activity: monitors, windows and a region to share, answered back to the portal.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.pill
import qs.services.state
import qs.ui
import qs.share.parts
import "nav.js" as Nav

// The island as the screen share picker (SharePicker has the request).
// Screens as live thumbnails, the open windows in two columns, a region,
// and Cancel / Share. Arrows move the selection over that grid, Enter
// shares, Esc or a click outside cancels. A keyboard activity ranked with
// the launcher, on the monitor that was focused when the portal asked.
Activity {
    id: view

    required property string screenName

    // The request on screen, kept while the content dissolves after the
    // answer so nothing jumps during the exit.
    property var request: null
    readonly property var windows: request ? request.windows : []
    readonly property var screens: Quickshell.screens
    readonly property int windowRows: Math.ceil(windows.length / 2)
    readonly property int maxWindowRows: 5
    readonly property int region: screens.length + windows.length
    // Flat index over screens, then windows, then the region.
    property int selected: 0

    // One thumbnail scale for every monitor, 0.11875 unless they would
    // not fit the 712 px row.
    readonly property real factor: Nav.factor(screens.map(s => Hyprland.monitorFor(s)?.width ?? s.width))

    readonly property real screensY: 110.1
    readonly property real windowsY: screensY + 4 + screenRow.height + (windows.length > 0 ? 16 + 18.1 + 8 : 0)
    readonly property real gridHeight: Math.min(windowRows, maxWindowRows) * 46 - (windowRows > 0 ? 2 : 0)
    readonly property real regionY: windowsY + gridHeight + 16 + 18.1 + 8
    readonly property real footY: regionY + 44 + 16

    name: "share" // i18n: not text
    priority: 100
    keyboard: true
    radius: 30
    wanted: SharePicker.request !== null && SharePicker.screen === screenName
    implicitWidth: 760
    implicitHeight: Math.round(footY + 34 + 18)
    onDismissRequested: SharePicker.cancel()

    onWantedChanged: {
        if (!wanted)
            return;
        request = SharePicker.request;
        selected = 0;
        grid.rewind();
        keys.forceActiveFocus();
    }

    function move(dx, dy) {
        selected = Nav.move(screens.length, windowRows, region, selected, dx, dy);
        reveal();
    }

    // Scrolls the windows so the selected one is in view.
    function reveal() {
        const w = selected - screens.length;
        if (w >= 0 && w < windows.length)
            grid.reveal(w);
    }

    // The answer for the selection, and what it is called on the island.
    function share() {
        const a = Nav.answer(screens, windows, region, selected);
        SharePicker.answer(a[0], a[1]);
    }

    ShareKeys {
        id: keys

        onMoved: (dx, dy) => view.move(dx, dy)
        onAccepted: view.share()
        onCancelled: SharePicker.cancel()
    }

    ShareHeading {
        shown: view.shown
        delay: 80
        detail: view.request ? SharePicker.detail(view.request.channel) : ""
    }

    SectionLabel {
        shown: view.shown
        delay: 100
        y: view.screensY - height - 8
        text: qsTrId("share.sharePickerView.screens")
    }

    ScreenRow {
        id: screenRow

        shown: view.shown
        delay: 120
        y: view.screensY + 4
        model: view.screens
        factor: view.factor
        active: view.wanted
        screenName: view.screenName
        selected: view.selected
        onPicked: index => view.selected = index
        onShared: view.share()
    }

    SectionLabel {
        shown: view.shown && view.windows.length > 0
        delay: 140
        y: view.windowsY - height - 8
        text: qsTrId("share.sharePickerView.windows")
    }

    WindowGrid {
        id: grid

        shown: view.shown && view.windows.length > 0
        delay: 160
        y: view.windowsY
        height: view.gridHeight
        model: view.windows
        offset: view.screens.length
        selected: view.selected
        onPicked: index => view.selected = index
        onShared: view.share()
    }

    RegionSection {
        shown: view.shown
        y: view.regionY
        selected: view.selected === view.region
        onPicked: view.selected = view.region
        onShared: view.share()
    }

    ShareFoot {
        shown: view.shown
        delay: 220
        y: view.footY
        onCancelled: SharePicker.cancel()
        onShared: view.share()
    }
}
