// The panel's pop-up menu, over the whole panel: a web app's Reload and Quit, and the tray apps behind the tray row's "+N".
import QtQuick
import qs.apps.discord
import qs.apps.slack
import qs.apps.telegram
import qs.apps.whatsapp
import qs.apps.ytmusic
import qs.services.state
import qs.ui

// One ContextMenu for the panel's two menus, drawn inside the island (a
// native popup would be another surface under its focus grab). Opens
// under the button that asked; `closed` lets the hub take the keys back.
ContextMenu {
    id: menu

    // A dock app's right-click menu: a web app running in the background
    // reloads its page or quits (its page is dropped until the next open).
    function showApp(app, button) {
        const page = ({ whatsapp: WhatsApp, slack: Slack, discord: Discord, telegram: Telegram, ytmusic: YouTubeMusic })[app.webApp] ?? null;
        if (page === null || !app.running)
            return;
        at(button, [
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
