// The rows of a dock app's right-click menu (see HubMenu.showApp).
import QtQuick
import qs.apps.discord
import qs.apps.slack
import qs.apps.telegram
import qs.apps.whatsapp
import qs.apps.ytmusic
import qs.glances
import qs.services.state
import qs.ui

QtObject {
    // `menu`: the HubMenu (for its screen name).
    function list(app, menu) {
        const page = ({
                whatsapp: WhatsApp,
                slack: Slack,
                discord: Discord,
                telegram: Telegram,
                ytmusic: YouTubeMusic
            })[app.webApp] ?? null;
        const rows = [
            {
                header: app.name
            },
            {
                text: qsTrId("panel.appRows.open"),
                glyph: Theme.glyph.openInNew,
                action: () => app.openRequested(menu.screenName)
            }
        ];
        if (app.entry !== null)
            rows.push({
                text: qsTrId("panel.appRows.newWindow"),
                glyph: Theme.glyph.plus,
                action: () => app.entry.execute()
            });
        if (page !== null && app.running)
            rows.push({
                text: qsTrId("panel.appRows.reload"),
                glyph: Theme.glyph.reload,
                action: () => page.reload()
            });
        rows.push({
            text: qsTrId("panel.appRows.unpinFromTheHub"),
            glyph: Theme.glyph.pinOff,
            action: () => IslaState.setHubApp(app.name, false)
        }, {
            separator: true
        }, {
            text: qsTrId("panel.appRows.quit").arg(app.name),
            glyph: Theme.glyph.power,
            danger: true,
            enabled: app.running,
            action: () => app.quitRequested()
        });
        return rows;
    }
}
