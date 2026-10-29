pragma ComponentBehavior: Bound

// The screen share picker activity: monitors, windows and a region to share, answered back to the portal.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.pill
import qs.services.state
import qs.ui
import qs.ui.scroll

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
    readonly property real factor: {
        let total = 0;
        for (const s of screens) {
            const m = Hyprland.monitorFor(s);
            total += m ? m.width : s.width;
        }
        const room = 712 - 20 * Math.max(0, screens.length - 1);
        return total > 0 ? Math.min(0.11875, room / total) : 0.11875;
    }

    readonly property real screensY: 110.1
    readonly property real windowsY: screensY + 4 + screenRow.height + (windows.length > 0 ? 16 + 18.1 + 8 : 0)
    readonly property real gridHeight: Math.min(windowRows, maxWindowRows) * 46 - (windowRows > 0 ? 2 : 0)
    readonly property real regionY: windowsY + gridHeight + 16 + 18.1 + 8
    readonly property real footY: regionY + 44 + 16

    name: "share"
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
        grid.contentY = 0;
        keys.forceActiveFocus();
    }

    // Rows of flat indexes, for the arrows.
    function rows() {
        const result = [[...Array(screens.length).keys()]];
        for (let r = 0; r < windowRows; r++)
            result.push([screens.length + 2 * r, screens.length + 2 * r + 1].filter(i => i < region));
        result.push([region]);
        return result;
    }

    function move(dx, dy) {
        const all = rows();
        let r = all.findIndex(row => row.includes(selected));
        let c = all[r].indexOf(selected);
        if (dy !== 0) {
            r = Math.max(0, Math.min(all.length - 1, r + dy));
            c = Math.min(c, all[r].length - 1);
            selected = all[r][c];
        } else {
            selected = Math.max(0, Math.min(region, selected + dx));
        }
        reveal();
    }

    // Scrolls the windows so the selected one is in view.
    function reveal() {
        const w = selected - screens.length;
        if (w < 0 || w >= windows.length)
            return;
        const top = Math.floor(w / 2) * 46;
        if (top < grid.contentY)
            grid.contentY = top;
        else if (top + 44 > grid.contentY + grid.height)
            grid.contentY = top + 44 - grid.height;
    }

    // The answer for the selection, and what it is called on the island.
    function share() {
        if (selected < screens.length) {
            const s = screens[selected];
            SharePicker.answer("screen:" + s.name, s.name);
        } else if (selected < region) {
            const w = windows[selected - screens.length];
            SharePicker.answer("window:" + w.handle, w.app || w.title);
        } else {
            SharePicker.answer("region", "Region");
        }
    }

    Item {
        id: keys

        focus: true
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape)
                SharePicker.cancel();
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                view.share();
            else if (event.key === Qt.Key_Left || event.key === Qt.Key_Backtab)
                view.move(-1, 0);
            else if (event.key === Qt.Key_Right || event.key === Qt.Key_Tab)
                view.move(1, 0);
            else if (event.key === Qt.Key_Up)
                view.move(0, -1);
            else if (event.key === Qt.Key_Down)
                view.move(0, 1);
            else
                return;
            event.accepted = true;
        }
    }

    ShareHeading {
        shown: view.shown
        delay: 80
        detail: view.request ? view.request.detail : ""
    }

    SectionLabel {
        shown: view.shown
        delay: 100
        y: view.screensY - height - 8
        text: "Screens"
    }

    Reveal {
        shown: view.shown
        delay: 120
        x: 24
        y: view.screensY + 4
        width: 712
        height: screenRow.height
        fromScale: 0.97

        Row {
            id: screenRow

            spacing: 20

            Repeater {
                model: view.screens

                ScreenTile {
                    factor: view.factor
                    active: view.wanted
                    // A screen that went away, a moment before its tile.
                    live: !!modelData && modelData.name !== view.screenName
                    selected: view.selected === index
                    anchors.bottom: parent ? parent.bottom : undefined
                    onPicked: view.selected = index
                    onShared: view.share()
                }
            }
        }
    }

    SectionLabel {
        shown: view.shown && view.windows.length > 0
        delay: 140
        y: view.windowsY - height - 8
        text: "Windows"
    }

    Reveal {
        shown: view.shown && view.windows.length > 0
        delay: 160
        x: 20
        y: view.windowsY
        width: 720
        height: view.gridHeight
        fromScale: 0.97

        Flickable {
            id: grid

            anchors.fill: parent
            contentHeight: view.windowRows * 46 - 2
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            Behavior on contentY {
                NumberAnimation {
                    duration: 180
                    easing.type: Easing.OutCubic
                }
            }

            Repeater {
                model: view.windows

                WindowRow {
                    required property var modelData
                    required property int index

                    x: (index % 2) * 363
                    y: Math.floor(index / 2) * 46
                    width: 357
                    icon: modelData.icon
                    title: modelData.title
                    detail: modelData.app
                    selected: view.selected === view.screens.length + index
                    onPicked: view.selected = view.screens.length + index
                    onShared: view.share()
                }
            }

            EdgeScroll {}
        }
    }

    SectionLabel {
        shown: view.shown
        delay: 180
        y: view.regionY - height - 8
        text: "Region"
    }

    Reveal {
        shown: view.shown
        delay: 200
        x: 20
        y: view.regionY
        width: 357
        height: 44
        fromScale: 0.97

        WindowRow {
            width: parent.width
            glyph: Theme.glyph.selectionDrag
            title: "Select a region"
            detail: "Drag over any screen"
            selected: view.selected === view.region
            onPicked: view.selected = view.region
            onShared: view.share()
        }
    }

    Reveal {
        shown: view.shown
        delay: 220
        x: 20
        y: view.footY
        width: 720
        height: 34
        fromScale: 0.97

        Row {
            anchors.right: parent.right
            spacing: 8

            ShareButton {
                text: "Cancel"
                onClicked: SharePicker.cancel()
            }
            ShareButton {
                primary: true
                glyph: Theme.glyph.monitorShare
                text: "Share"
                onClicked: view.share()
            }
        }
    }
}
