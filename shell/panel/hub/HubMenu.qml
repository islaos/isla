// The panel's pop-up menu, over the whole panel: a web app's Reload and Quit, and the tray apps behind the tray row's "+N".
import QtQuick
import qs.apps.discord
import qs.apps.slack
import qs.apps.telegram
import qs.apps.whatsapp
import qs.apps.ytmusic
import qs.notifications
import qs.notifications.notice
import qs.services.state
import qs.ui

// One ContextMenu for the panel's two menus, drawn inside the island (a
// native popup would be another surface under its focus grab). Opens
// under the button that asked; `closed` lets the hub take the keys back.
ContextMenu {
    id: menu

    property string screenName

    // A dock app's right-click menu: the app's name as its header, Open, New
    // window (a desktop entry's app), Unpin from the hub, and for a web app
    // running in the background Reload; Quit when it runs (its page is
    // dropped until the next open).
    function showApp(app, button) {
        const page = ({ whatsapp: WhatsApp, slack: Slack, discord: Discord, telegram: Telegram, ytmusic: YouTubeMusic })[app.webApp] ?? null;
        const list = [
            {
                header: app.name
            },
            {
                text: "Open",
                glyph: Theme.glyph.openInNew,
                action: () => app.openRequested(menu.screenName)
            }
        ];
        if (app.entry !== null)
            list.push({
                text: "New window",
                glyph: Theme.glyph.plus,
                action: () => app.entry.execute()
            });
        if (page !== null && app.running)
            list.push({
                text: "Reload",
                glyph: Theme.glyph.reload,
                action: () => page.reload()
            });
        list.push({
            text: "Unpin from the hub",
            glyph: Theme.glyph.pinOff,
            action: () => IslaState.setHubApp(app.name, false)
        }, {
            separator: true
        }, {
            text: "Quit " + app.name,
            glyph: Theme.glyph.power,
            danger: true,
            enabled: app.running,
            action: () => app.quitRequested()
        });
        at(button, list);
    }

    // A glance tile's right-click menu: its name, Open and Hide from the hub.
    function showGlance(def, button, open) {
        at(button, [
            {
                header: def.label
            },
            {
                text: "Open",
                glyph: Theme.glyph.openInNew,
                action: open
            },
            {
                text: "Hide from the hub",
                glyph: Theme.glyph.eyeOff,
                action: () => IslaState.setHubGlance(def.name, false)
            }
        ]);
    }

    // A history row's right-click menu at the pointer (`x`, `y` in `row`):
    // the app as its header, Open, Mute for an hour, then Dismiss.
    function showNote(n, row, x, y) {
        const app = n.appName || "Notification";
        const muted = NoticeMute.isMuted(n);
        const p = row.mapToItem(menu, x, y);
        popup(p.x, p.y, [
            {
                header: app
            },
            {
                text: "Open",
                glyph: Theme.glyph.openInNew,
                action: () => NotificationCenter.open(n)
            },
            {
                text: muted ? "Unmute " + app : "Mute " + app + " for an hour",
                glyph: Theme.glyph.bellOff,
                action: () => NoticeMute.mute(n, 3600000)
            },
            {
                separator: true
            },
            {
                text: "Dismiss",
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

    function at(button, list) {
        const p = button.mapToItem(menu, 0, button.height + 6);
        popup(p.x, p.y, list);
    }
}
