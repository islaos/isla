// Discord activity: the island grows into a zoomable window hosting the shared Discord web page.
import qs.apps.web

// Discord inside the island, opened from IPC (toggleDiscord, Super+G):
// 1100x720 on a 1440p monitor, scaled with the monitor's logical height,
// and zoomed with Ctrl+= / Ctrl+- / Ctrl+0 (see WebAppView). Never
// narrower than 940, the narrowest window Discord's desktop app allows,
// which keeps the server rail, the channel list and the chat side by side.
WebAppView {
    app: Discord
    name: "discord"
    baseWidth: 1100
    baseHeight: 720
    minWidth: 940
}
