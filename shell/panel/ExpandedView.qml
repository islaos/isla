// The Home panel activity: clock, weather, status buttons, huddle, media, app dock, tray and notifications.
import QtQuick
import qs.apps.slack
import qs.apps.whatsapp
import qs.apps.slack.calls
import qs.notifications
import qs.pill
import qs.services.system
import qs.services.state
import qs.ui

// The panel a click on Home opens. The time grows where the compact
// clock sat in spirit, with the weather beside it; the status trio becomes
// buttons into Noctalia's control center. Below, inset sections concentric
// with the pill stack up: the Slack huddle you are in, what is playing,
// the island's own apps, the tray apps, and recent notifications.
Activity {
    id: expanded

    // The deck opened the panel; the window owns that state.
    property bool open: false

    // Esc or a click outside the island: back to Home.
    signal closeRequested
    // Output this island is on: the app buttons open their view here.
    property string screenName

    readonly property int pad: 16
    readonly property int gap: 12
    readonly property bool hasMedia: Media.active
    readonly property bool hasHuddle: SlackCalls.huddle !== null

    // A live huddle takes the media card's slot; media moves under it.
    readonly property real huddleY: pad + 50 + gap
    readonly property real mediaY: huddleY + (hasHuddle ? huddle.implicitHeight + gap : 0)
    readonly property real appsY: mediaY + (hasMedia ? media.implicitHeight + gap : 0)
    readonly property real trayY: appsY + 40 + gap
    readonly property real historyY: trayY + 40 + gap

    // The tray item whose menu the panel shows in place of the history,
    // drawn by the island (TrayMenu) instead of the app's toolkit.
    property var menuItem: null

    function showMenu(item) {
        menuItem = item;
        trayMenu.forceActiveFocus();
    }

    function toggleMenu(item) {
        if (menuItem === item)
            menuItem = null;
        else
            showMenu(item);
    }

    // A dock app's right-click menu: a web app running in the background
    // reloads its page or quits (its page is dropped until the next open).
    function showAppMenu(app, button) {
        const page = app.webApp === "slack" ? Slack : app.webApp === "whatsapp" ? WhatsApp : null;
        if (page === null || !app.running)
            return;
        const at = button.mapToItem(expanded, 0, button.height + 6);
        appMenu.popup(at.x, at.y, [
            {
                text: "Reload",
                glyph: Theme.glyph.reload,
                action: () => page.reload()
            },
            {
                separator: true
            },
            {
                text: "Quit " + app.name,
                glyph: Theme.glyph.power,
                danger: true,
                action: () => app.quitRequested()
            }
        ]);
    }

    name: "expanded"
    priority: 50
    // A keyboard activity like the launcher: Esc and a click outside the
    // island close it (an open tray menu first).
    wanted: open
    keyboard: open
    onDismissRequested: {
        menuItem = null;
        closeRequested();
    }
    onOpenChanged: if (!open)
        appMenu.close()
    radius: 34
    implicitWidth: 420
    implicitHeight: historyY + (menuItem !== null ? trayMenu.implicitHeight : history.implicitHeight) + gap

    Reveal {
        id: header

        shown: expanded.shown
        delay: 70
        x: expanded.pad + 4
        y: expanded.pad
        width: expanded.width - 2 * expanded.pad - 4
        height: 50
        transformOrigin: Item.Left

        PanelHeader {
            anchors.verticalCenter: parent.verticalCenter
            statusHovered: buttons.hovered
            statusCaption: buttons.caption
        }
    }

    Reveal {
        shown: expanded.shown
        delay: 110
        anchors.right: parent.right
        anchors.rightMargin: expanded.pad
        y: expanded.pad + 5
        width: buttons.implicitWidth
        height: 40
        transformOrigin: Item.Right

        StatusButtons {
            id: buttons
        }
    }

    Reveal {
        shown: expanded.shown && expanded.hasHuddle
        delay: 130
        x: 12
        y: expanded.huddleY
        width: expanded.width - 24
        height: huddle.implicitHeight
        fromScale: 0.97

        HuddleCard {
            id: huddle

            anchors.fill: parent
            screenName: expanded.screenName
        }
    }

    Reveal {
        shown: expanded.shown && expanded.hasMedia
        delay: 140
        x: 12
        y: expanded.mediaY
        width: expanded.width - 24
        height: media.implicitHeight
        fromScale: 0.97

        MediaCard {
            id: media

            anchors.fill: parent
            live: expanded.shown
        }
    }

    // The island's own apps, icon only (AppDock).
    Reveal {
        shown: expanded.shown
        delay: 155
        x: 12
        y: expanded.appsY
        width: expanded.width - 24
        height: 40
        fromScale: 0.97

        AppDock {
            anchors.fill: parent
            screenName: expanded.screenName
            onMenuRequested: (app, button) => expanded.showAppMenu(app, button)
        }
    }

    Reveal {
        shown: expanded.shown
        delay: 170
        x: 12
        y: expanded.trayY
        width: expanded.width - 24
        height: 40
        fromScale: 0.97

        TrayRow {
            anchors.fill: parent
            menuItem: expanded.menuItem
            onShowMenuRequested: item => expanded.showMenu(item)
            onToggleMenuRequested: item => expanded.toggleMenu(item)
        }
    }

    Reveal {
        shown: expanded.shown && expanded.menuItem === null
        delay: 200
        x: 12
        y: expanded.historyY
        width: expanded.width - 24
        height: history.implicitHeight
        fromScale: 0.97

        NotificationHistory {
            id: history

            anchors.fill: parent
            hold: expanded.shown
            screenName: expanded.screenName
        }
    }

    Reveal {
        shown: expanded.shown && expanded.menuItem !== null
        delay: 40
        x: 12
        y: expanded.historyY
        width: expanded.width - 24
        height: trayMenu.implicitHeight
        fromScale: 0.97
        transformOrigin: Item.Top

        TrayMenu {
            id: trayMenu

            anchors.fill: parent
            item: expanded.menuItem
            focus: true
            onClosed: expanded.menuItem = null
            Keys.onEscapePressed: back()
        }
    }

    // The dock apps' right-click menu, over the whole panel.
    ContextMenu {
        id: appMenu
    }
}
