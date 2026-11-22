// YouTube Music activity: the island grows into a zoomable window hosting the shared YouTube Music page.
import qs.apps.web

// YouTube Music inside the island, opened from IPC (isla-ytmusic toggle,
// Super+Y): 1100x700 on a 1440p monitor, scaled with the monitor's
// logical height, and zoomed with Ctrl+= / Ctrl+- / Ctrl+0 (see
// WebAppView). Never narrower than 940: under it the page folds its
// sidebar into a rail.
WebAppView {
    app: YouTubeMusic
    name: "ytmusic"
    baseWidth: 1100
    baseHeight: 700
    minWidth: 940
}
