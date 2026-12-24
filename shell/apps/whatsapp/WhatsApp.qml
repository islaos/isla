pragma Singleton

// WhatsApp service: WhatsApp Web as the island's web app, its links, unread count and saved state.

import QtQuick
import QtWebEngine
import Quickshell
import qs.apps.web
import qs.services.state

// WhatsApp Web for the island: one page shared by every monitor (see
// WebApp for the page, its profile and what surrounds it).
//
// The injected style restyles it into the island's theme and the script
// reshapes it (the folding chat list, the Ctrl+K switcher, recent chats in
// the header, Back and Forward between chats, the shared zoom keys, replies
// from the island's banners); their partials are under web/, in the order
// below.
WebApp {
    id: root

    appId: "whatsapp"
    appName: "WhatsApp"
    // ISLA_WHATSAPP_URL loads another page in the same view, e.g. a local
    // file to try the file picker or link handling without WhatsApp.
    home: Quickshell.env("ISLA_WHATSAPP_URL") || "https://web.whatsapp.com/"
    running: IslaState.whatsappRunning
    screen: IslaState.whatsappScreen
    // Whether the chat list is folded lives in IslaState (state.json).
    pageState: `window.__islaFolded = ${IslaState.whatsappFolded};`
    // Demo mode's blur (html.isla-demo) last, so it wins the cascade.
    styles: restyled ? ["css/palette.css", "css/layout.css", "css/header.css", "css/recents.css", "css/switcher.css", "css/login.css", "css/demo.css"] : ["css/demo.css"]
    // In the site's own look, only what the island needs.
    scripts: restyled ? ["js/core.js", "js/drawer.js", "js/switcher.js", "js/recents.js", "js/history.js", "js/menu.js", "js/sync.js", "js/keys.js", "js/reply.js", "/apps/web/js/zoom.js", "/apps/web/js/scrollbars.js", "js/start.js"] : ["js/core.js", "js/switcher.js", "js/history.js", "js/reply.js", "/apps/web/js/zoom.js", "js/plain/watch.js"]
    zoom: IslaState.whatsappZoom
    // Calls and voice notes need the microphone and camera.
    permissions: [WebEnginePermission.PermissionType.Notifications, WebEnginePermission.PermissionType.MediaAudioCapture, WebEnginePermission.PermissionType.MediaVideoCapture, WebEnginePermission.PermissionType.MediaAudioVideoCapture, WebEnginePermission.PermissionType.ClipboardReadWrite]
    // The call window at /call/popout.
    popupTitle: "WhatsApp call"
    popupSize: Qt.size(420, 640)

    // The script reports through console messages: "isla:folded:1" for the
    // chat list, "isla:quit" from the menu's Quit.
    onPageMessage: message => {
        const m = /^isla:folded:([01])$/.exec(message);
        if (m)
            IslaState.setWhatsappFolded(m[1] === "1");
        else if (message === "isla:quit")
            IslaState.quitWebApp("whatsapp");
    }
    // WhatsApp keeps the total of unread chats in the title, "(3)
    // WhatsApp"; the island's WhatsApp button badges it.
    onPageTitle: title => {
        const m = /^\((\d+)\)/.exec(title);
        IslaState.whatsappUnread = m ? Number(m[1]) : 0;
    }
    onStopped: IslaState.whatsappUnread = 0
    onOpenRequested: IslaState.openWebApp("whatsapp")
    onCloseRequested: IslaState.closeWebApp("whatsapp")

    // Opens a link (see WhatsAppLinks.webUrlOf) in the view, shown on the
    // focused monitor. False, with nothing opened, for a link it has no
    // page for.
    function openUrl(link) {
        const target = WhatsAppLinks.webUrlOf(link);
        if (target === null)
            return false;
        if (target !== "") {
            if (view !== null)
                view.url = target;
            else
                startUrl = target;
        }
        IslaState.openWebApp("whatsapp");
        return true;
    }
}
