// Telegram activity: the island grows into a zoomable window hosting the shared Telegram Web page.
import qs.apps.web

// Telegram inside the island, opened from IPC (toggleTelegram, Super+T):
// 960x660 on a 1440p monitor, scaled with the monitor's logical height,
// and zoomed with Ctrl+= / Ctrl+- / Ctrl+0 (see WebAppView). Never
// narrower than 760: under it Telegram Web A folds the chat list away and
// shows one pane at a time.
WebAppView {
    app: Telegram
    name: "telegram"
    baseWidth: 960
    baseHeight: 660
    minWidth: 760
}
