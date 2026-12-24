pragma Singleton

// Discord service: Discord's web app as the island's web app, its links, unread count and saved state.

import QtQuick
import QtWebEngine
import Quickshell
import qs.apps.web
import qs.services.state

// Discord for the island: its web app, one page shared by every monitor
// (see WebApp for the page, its profile and what surrounds it). Its links
// are DiscordLinks'.
//
// The injected style restyles it into the island's theme (its palette,
// the layout fitted to the pill, the sign-in screen, Demo mode's blur) and
// the script adds the shared zoom keys; their partials are under web/, in
// the order below. Voice and video channels need the microphone, the
// camera and, for Go Live, the desktop.
WebApp {
    id: root

    appId: "discord"
    appName: "Discord"
    // ISLA_DISCORD_URL loads another page in the same view, e.g. a local
    // file to try link handling without Discord.
    home: Quickshell.env("ISLA_DISCORD_URL") || "https://discord.com/app"
    running: IslaState.discordRunning
    screen: IslaState.discordScreen
    // Demo mode's blur (html.isla-demo) last, so it wins the cascade.
    styles: restyled ? ["css/palette.css", "css/layout.css", "css/login.css", "css/demo.css"] : ["css/demo.css"]
    // In the site's own look, only what the island needs.
    scripts: restyled ? ["js/core.js", "/apps/web/js/zoom.js", "/apps/web/js/scrollbars.js", "js/start.js"] : ["js/core.js", "/apps/web/js/zoom.js", "js/start.js"]
    zoom: IslaState.discordZoom
    permissions: [WebEnginePermission.PermissionType.Notifications, WebEnginePermission.PermissionType.MediaAudioCapture, WebEnginePermission.PermissionType.MediaVideoCapture, WebEnginePermission.PermissionType.MediaAudioVideoCapture, WebEnginePermission.PermissionType.DesktopVideoCapture, WebEnginePermission.PermissionType.DesktopAudioVideoCapture, WebEnginePermission.PermissionType.ClipboardReadWrite]
    capturesScreen: true
    popupTitle: "Discord window"
    popupSize: Qt.size(520, 680)

    // Discord counts unread mentions and direct messages in the title,
    // "(3) Discord | #general | Server"; the island's Discord button
    // badges it.
    onPageTitle: title => {
        const m = /^\((\d+)\)/.exec(title);
        IslaState.discordUnread = m ? Number(m[1]) : 0;
    }
    onStopped: IslaState.discordUnread = 0
    onOpenRequested: IslaState.openWebApp("discord")
    onCloseRequested: IslaState.closeWebApp("discord")

    // Opens a link (see DiscordLinks.webUrlOf) in the view, shown on the
    // focused monitor. False, with nothing opened, for a link it has no
    // page for.
    function openUrl(link) {
        const target = DiscordLinks.webUrlOf(link);
        if (target === null)
            return false;
        if (target !== "") {
            if (view !== null)
                view.url = target;
            else
                startUrl = target;
        }
        IslaState.openWebApp("discord");
        return true;
    }
}
