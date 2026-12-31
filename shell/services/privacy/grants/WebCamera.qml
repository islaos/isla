pragma Singleton

// Which of Isla's own web apps was let use the camera this session, to name a camera the island's own processes (QtWebEngine) hold or read.
import QtQuick
import Quickshell

// QtWebEngine opens the camera from Isla's own processes, so neither the
// holder's process name nor its PipeWire client says which web app asked.
// WebApp's answerPermission records each web app it grants the camera
// to. Only when exactly one did is the camera named after it; otherwise
// (none this session, as the profile remembers older answers and asks no
// more, or several) it is "Isla", never a guess.
Singleton {
    id: root

    property var granted: []

    readonly property string app: granted.length === 1 ? granted[0] : "Isla" // i18n: not text

    function grant(appName) {
        if (!granted.includes(appName))
            granted = granted.concat([appName]);
    }
}
