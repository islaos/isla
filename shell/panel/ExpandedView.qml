// The Home panel activity, Isla's hub: clock, weather, status, the live strip, the widget grid, tray and tools.
import QtQuick
import Quickshell
import qs.panel.hub
import qs.panel.sections
import qs.pill
import qs.services.state

// The panel a click on Home (or Super+I) opens. The time grows where the
// compact clock sat, with the weather beside it; the status trio becomes
// buttons into the Control center. Those stay put, as does what is live.
// Below, the user's widgets on a 4 column grid scroll past the height cap,
// and the tray with the tools is the footer. A widget or live chip opens
// its glance's card, which closes back here. Keys: Tab between sections,
// arrows inside, Enter opens, Esc closes.
Activity {
    id: expanded

    // This island's deck: whether the panel is open, and where hub
    // components open their glance.
    required property var deck
    // Output this island is on: the app buttons open their view here.
    property string screenName

    // The parts' ids the panel's keys and sizes read.
    property alias buttons: head.buttons
    property alias strip: upper.strip
    property alias grid: upper.grid
    property alias tray: lower.tray
    property alias tools: lower.tools
    property alias trayMenu: lower.trayMenu
    property alias editBar: lower.editBar
    readonly property alias edit: editing.edit

    readonly property int pad: 16
    readonly property int gap: 12
    readonly property var screen: Quickshell.screens.find(s => s.name === screenName) ?? null
    // 640 px at most, less on a small screen.
    readonly property real cap: screen ? Math.min(640, screen.height / Theme.ui - 64) : 640

    readonly property real liveY: pad + 50 + gap
    readonly property real gridY: liveY + (strip.count > 0 ? strip.implicitHeight + gap : 0)
    readonly property real footHeight: edit.editing ? 76 : 40 + (menuItem !== null ? gap + trayMenu.implicitHeight : 0)
    readonly property real gridHeight: Math.min(grid.fullHeight, Math.max(136, cap - gridY - gap - footHeight - 14))
    readonly property real footY: gridY + (gridHeight > 0 ? gridHeight + gap : 0)

    function hubState() {
        return link.report();
    }

    // The tray item whose menu the panel shows under the tray, drawn by
    // the island (TrayMenu) instead of the app's toolkit.
    property var menuItem: null

    function showMenu(item) {
        menuItem = item;
        trayMenu.forceActiveFocus();
    }

    function closeMenu() {
        menuItem = null;
        keys.forceActiveFocus();
    }

    name: "expanded" // i18n: not text
    priority: 50
    // A keyboard activity like the launcher: Esc and a click outside the
    // island close it (an open tray menu first).
    wanted: deck.openView === "panel"
    keyboard: wanted
    onDismissRequested: {
        menuItem = null;
        edit.exit();
        deck.close("outside");
    }
    onWantedChanged: if (!wanted) {
        appMenu.close();
        edit.exit();
    }
    // The hub's keys start fresh whenever the island closes (closed()
    // fires only then, not for a view the panel opened and gets back
    // from), so back from a card the focus is where it was. Taken after
    // the morph's own focus handling, as the edit row does.
    onShownChanged: if (shown)
        Qt.callLater(refocus)

    // The keys go to whatever is on top: the tray menu, the open pop-up
    // menu (which holds them itself), else the hub.
    function refocus() {
        if (!shown || deck.wantsKeyboard)
            return;
        if (menuItem !== null)
            trayMenu.forceActiveFocus();
        else if (!appMenu.open)
            keys.forceActiveFocus();
    }

    radius: 34
    implicitWidth: 420
    implicitHeight: edit.gallery ? cap : footY + footHeight + 14
    Component.onCompleted: deck.panel = expanded

    property alias keys: keys
    readonly property alias appMenu: editing.menu

    HubLink {
        id: link

        panel: expanded
    }

    HubKeys {
        id: keys

        sections: groups.list
        onEscapePressed: expanded.deck.close("esc")
    }

    HubGroups {
        id: groups

        panel: expanded
    }

    HubHeadRow {
        id: head

        panel: expanded
    }

    HubUpper {
        id: upper

        panel: expanded
    }

    HubLower {
        id: lower

        panel: expanded
    }

    // The gallery and the pop-up menu lie over the whole panel.
    HubEdit {
        id: editing

        panel: expanded
    }
}
