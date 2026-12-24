// The `isla-ytmusic` IPC target: toggles YouTube Music (Super+Y), opens, closes and quits it, and opens its links.
import QtQuick
import Quickshell.Io
import qs.services.state

// `qs -c isla ipc call isla-ytmusic toggle`. shell.qml creates it. The
// page loads on the first open and keeps playing in the background
// afterwards, until quit.
IpcHandler {
    target: "isla-ytmusic"

    function toggle(): void {
        IslaState.toggleWebApp("ytmusic");
    }

    function open(): void {
        IslaState.openWebApp("ytmusic");
    }

    function close(): void {
        IslaState.closeWebApp("ytmusic");
    }

    // Opens a music.youtube.com link (a song, playlist, album, artist or
    // search) in the view. Prints "opened" or "unsupported". isla-open is
    // the handler that calls it.
    function openUrl(url: string): string {
        return IslaState.appsEnabled.ytmusic && YouTubeMusic.openUrl(url) ? "opened" : "unsupported";
    }

    // Stops the background page, and what it plays, until the next open.
    function quit(): void {
        IslaState.quitWebApp("ytmusic");
    }
}
