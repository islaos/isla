// WhatsApp activity: the island grows into a window hosting the shared WhatsApp Web page.
import qs.apps.web

// WhatsApp inside the island, opened from IPC (toggleWhatsApp, Super+W):
// a 900x620 screen on a 1440p monitor, never narrower than WhatsApp's
// two-pane layout. The page is zoomed by the monitor's scale, so it lays
// out identically everywhere (see WebAppView).
WebAppView {
    app: WhatsApp
    name: "whatsapp"
    baseWidth: 900
    baseHeight: 620
    minWidth: 760
}
