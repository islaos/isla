// The panel's pop-up menu, over the whole panel: a web app's Reload and Quit, and the tray apps behind the tray row's "+N".
import QtQuick
import qs.notifications
import qs.notifications.notice
import qs.services.state
import qs.ui

// One ContextMenu for the panel's menus, drawn inside the island (a
// native popup would be another surface under its focus grab). Opens
// under the button that asked; `closed` lets the hub take the keys back.
// The row lists live in AppRows and TrayRows.
ContextMenu {
    id: menu

    property string screenName
    // The tray item whose menu is open and the row that asked for it, so
    // the list can be rebuilt once the app's own Quit row has loaded.
    property var trayFor: null
    property var trayRow: null
    property Item trayButton: null

    // A dock app's right-click menu: Open, New window, Reload, Unpin, Quit.
    function showApp(app, button) {
        at(button, appRows.list(app, menu));
    }

    // A history row's right-click menu at the pointer (`x`, `y` in `row`):
    // the app as its header, Open, Mute for an hour, then Dismiss.
    function showNote(n, row, x, y) {
        const app = n.appName || qsTrId("panel.hubMenu.notification");
        const muted = NoticeMute.isMuted(n);
        const p = row.mapToItem(menu, x, y);
        trayFor = null;
        popup(p.x, p.y, [
            {
                header: app
            },
            {
                text: qsTrId("panel.hubMenu.open"),
                glyph: Theme.glyph.openInNew,
                action: () => NotificationCenter.open(n)
            },
            {
                text: muted ? qsTrId("panel.hubMenu.unmute").arg(app) : qsTrId("panel.hubMenu.muteForAnHour").arg(app),
                glyph: Theme.glyph.bellOff,
                action: () => NoticeMute.mute(n, 3600000)
            },
            {
                separator: true
            },
            {
                text: qsTrId("panel.hubMenu.dismiss"),
                glyph: Theme.glyph.close,
                action: () => NotificationCenter.dismiss(n)
            }
        ]);
    }

    // The tray apps behind "+N" (`tray` a TrayRow): their names; a pick is
    // the app's left click.
    function showTray(tray, button) {
        at(button, tray.hidden.map(item => ({
                    text: item.tooltipTitle || item.title || item.id,
                    action: () => tray.open(item)
                })));
    }

    // A widget's right-click menu at the pointer (`x`, `y` in `cell`).
    function showWidget(cell, x, y, list) {
        const p = cell.mapToItem(menu, x, y);
        trayFor = null;
        popup(p.x, p.y, list);
    }

    // The apps behind the apps widget's "+N".
    function showApps(apps, button, screen) {
        at(button, apps.map(app => ({
                    text: app.title,
                    glyph: app.glyph,
                    action: () => app.openRequested(screen)
                })));
    }

    // A tray icon's right-click menu (`tray` a TrayRow): Open, "App menu"
    // and Quit, which runs the Quit row of the app's own menu, else closes
    // its window, and is dimmed when it can do neither.
    function showTrayItem(tray, item, button) {
        trayRow = tray;
        trayButton = button;
        quit.item = item;
        at(button, trayRows.list(item, tray, quit));
        trayFor = item;
    }

    // Any other menu drops trayFor, so a late canQuit change cannot
    // swap the tray rows in.
    function at(button, list) {
        trayFor = null;
        const p = button.mapToItem(menu, 0, button.height + 6);
        popup(p.x, p.y, list);
    }

    AppRows {
        id: appRows
    }

    TrayRows {
        id: trayRows
    }

    TrayQuit {
        id: quit

        // The app's menu loads after the right click: refill the open list.
        onCanQuitChanged: if (menu.open && menu.trayFor !== null)
            menu.items = trayRows.list(menu.trayFor, menu.trayRow, quit)
    }
}
