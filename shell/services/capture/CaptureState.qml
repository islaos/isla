// CaptureState: the data of a Capture session (mode, target, phase, region, countdown, windows, menu, the direct shot) and what is derived from it and the saved preferences.
import QtQuick
import Quickshell
import qs.services.annotate
import qs.services.state
import "folders.js" as Folders

Singleton {
    id: root

    // "screenshot" or "record".
    property string mode: "screenshot"
    // A screenshot's "area", "window", "monitor" or "text" (text from a
    // region); a recording's "region" or "monitor".
    property string target: "area"
    // "" (choosing), "region" (a recording's region, adjustable until
    // Record) or "countdown".
    property string phase: ""
    property rect region: Qt.rect(0, 0, 0, 0)
    // The countdown's seconds left.
    property int left: 0
    // The windows on the session's monitor, topmost first, and the active
    // one, in layer coordinates.
    property var windows: []
    property rect activeWindow: Qt.rect(0, 0, 0, 0)
    property bool listed: false
    // The pick list over the screen ("audio", "options", "folder", ""),
    // under the bar button at `menuX` on the monitor.
    property string menu: ""
    property real menuX: 0
    // A direct shot's target ("monitor", "window") until its copy is in.
    property string direct: ""
    property var pending: null

    readonly property bool active: Annotate.active && Annotate.stage === "capture"
    readonly property int delay: [0, 3, 10].includes(IslaState.saved.captureDelay) ? IslaState.saved.captureDelay : 0
    readonly property bool pointer: mode === "record" ? IslaState.saved.recordPointer : IslaState.saved.capturePointer
    readonly property string folderKind: mode === "record" ? "record" : "shot"
    readonly property string folderKey: mode === "record" ? IslaState.saved.recordFolder : IslaState.saved.captureFolder
    readonly property string folderLabel: Folders.label(folderKind, folderKey)
}
