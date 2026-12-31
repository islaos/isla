// Whether an illustration's loop runs: while its group is in use, the window shows, no game runs and motion is allowed.
import QtQuick
import qs.services.games
import qs.services.state

// In use: hovered, focused, or `watched` changed in the last 2.4 s. A
// loop binds `paused: !gate.running`, so it stops on the frame it is on.
// While one exists the games watch is held, to know of a running game.
QtObject {
    id: gate

    required property Item item
    property bool hovered: false
    property bool focused: false
    property var watched

    readonly property bool running: (hovered || focused || recent.running) && (item.Window.window?.visible ?? false) && Games.running.length === 0 && !Theme.reducedMotion

    onWatchedChanged: recent.restart()
    Component.onCompleted: Games.hold()
    Component.onDestruction: Games.release()

    readonly property Timer recent: Timer {
        interval: 2400
    }
}
