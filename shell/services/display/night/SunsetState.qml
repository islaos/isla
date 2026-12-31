// The data of Hyprsunset: the neutral temperature, what the screen shows and where the ease goes, the ease's progress, and why hyprsunset failed.
import QtQuick
import Quickshell

Scope {
    id: root

    readonly property int neutral: 6500
    readonly property string bin: Quickshell.env("ISLA_HYPRSUNSET") || "hyprsunset" // i18n: not text
    readonly property string instance: Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || "" // i18n: not text
    // What the screen shows (the last step sent), and where the ease goes.
    property int kelvin: neutral
    property int target: neutral
    // hyprsunset failed to start or quit by itself while needed, and why.
    property bool failed: false
    property string reason: ""

    // Private: the ease in progress.
    property int from: neutral
    property int steps: 0
    property int done: 0
    // Private: the last exit's code, and the one start retry spent.
    property int exitCode: 0
    property bool restarted: false
}
