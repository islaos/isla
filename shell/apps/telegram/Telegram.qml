pragma Singleton

// Telegram service: Telegram Web A as the island's web app, its links, unread count and saved state.

import QtQuick
import QtWebEngine
import Quickshell
import qs.apps.web
import qs.services.state

// Telegram for the island: Telegram Web's "A" client, one page shared by
// every monitor (see WebApp for the page, its profile and what surrounds
// it). Its links are TelegramLinks'.
//
// The injected style restyles it into the island's theme (its palette,
// the layout fitted to the pill, the sign-in screen, Demo mode's blur) and
// the script adds the shared zoom keys; their partials are under web/, in
// the order below. Calls need the microphone and the camera.
WebApp {
    id: root

    appId: "telegram"
    appName: "Telegram"
    // ISLA_TELEGRAM_URL loads another page in the same view, e.g. a local
    // file to try link handling without Telegram.
    home: Quickshell.env("ISLA_TELEGRAM_URL") || "https://web.telegram.org/a/"
    running: IslaState.telegramRunning
    screen: IslaState.telegramScreen
    // Demo mode's blur (html.isla-demo) last, so it wins the cascade.
    styles: restyled ? ["css/palette.css", "css/layout.css", "css/login.css", "css/demo.css"] : ["css/demo.css"]
    // In the site's own look, only what the island needs.
    scripts: restyled ? ["js/core.js", "/apps/web/js/zoom.js", "/apps/web/js/scrollbars.js", "js/start.js"] : ["js/core.js", "/apps/web/js/zoom.js", "js/start.js"]
    zoom: IslaState.telegramZoom
    permissions: [WebEnginePermission.PermissionType.Notifications, WebEnginePermission.PermissionType.MediaAudioCapture, WebEnginePermission.PermissionType.MediaVideoCapture, WebEnginePermission.PermissionType.MediaAudioVideoCapture, WebEnginePermission.PermissionType.ClipboardReadWrite]
    popupTitle: "Telegram window"
    popupSize: Qt.size(420, 640)

    // Web A reports its unread total, the same number its own tab badge
    // shows, through navigator.setAppBadge (its title only names the open
    // chat). From the first frame on, the page's call reaches the console
    // as "isla:unread:N" instead, defined here when the engine lacks it.
    earlyScript: `(() => {
    if (window.__islaBadge)
        return;
    window.__islaBadge = true;
    const report = n => {
        console.info("isla:unread:" + Math.max(0, Math.floor(Number(n) || 0)));
        return Promise.resolve();
    };
    navigator.setAppBadge = report;
    navigator.clearAppBadge = () => report(0);
})();`
    onPageMessage: message => {
        const m = /^isla:unread:(\d+)$/.exec(message);
        if (m)
            IslaState.telegramUnread = Number(m[1]);
    }
    onStopped: IslaState.telegramUnread = 0
    onOpenRequested: IslaState.openWebApp("telegram")
    onCloseRequested: IslaState.closeWebApp("telegram")

    // Opens a link (see TelegramLinks.webUrlOf) in the view, shown on the
    // focused monitor. False, with nothing opened, for a link it has no
    // page for. The link is a full load of Web A (see TelegramLinks).
    function openUrl(link) {
        const target = TelegramLinks.webUrlOf(link);
        if (target === null)
            return false;
        if (target !== "") {
            if (view !== null)
                view.url = target;
            else
                startUrl = target;
        }
        IslaState.openWebApp("telegram");
        return true;
    }
}
