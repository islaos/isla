// Isla.Viewer's ViewVideo (a video or an animated picture played by the sandboxed player, its sound back as PCM): one of the files importing Isla.Viewer, compiled by URL in ViewerKit.
import Isla.Viewer
import qs.services.state

// The box follows the interface size, never the body's reveal scale, so
// the player starts once per open.
ViewVideo {
    uiScale: Theme.ui
}
