// The Games page's Overlay: Show overlay, what it shows (FPS, Compact, Detailed) and where, then the keys that work in game.
import QtQuick
import qs.apps.settings.parts
import qs.control.display
import qs.control.parts
import qs.services.state
import qs.settings
import "games.js" as Rules

// MangoHud's overlay in every game launched from Steam. Hidden, the limit
// still applies. Three keyboard stops (`focusAt`): the switch, the preset
// and the position (Left and Right move them). Changes go out as
// `changed(settings)`; the page saves them.
Group {
    id: group

    property var settings
    property int focusAt: -1

    readonly property var overlay: settings.overlay
    readonly property var presetLines: ({
            fps: qsTrId("settings.overlayGroup.frameRateAndFrameTime"),
            compact: qsTrId("settings.overlayGroup.oneLineFrameRateCpu"),
            detailed: qsTrId("settings.overlayGroup.everyCoreGpuClocksAnd")
        })

    signal changed(var settings)

    function press(k) {
        if (k === 0)
            shown.flip();
    }

    function adjust(k, dir) {
        if (k === 0)
            return false;
        (k === 1 ? preset : position).move(dir);
        return true;
    }

    function set(key, value) {
        changed(Rules.withOverlay(settings, key, value));
    }

    Caption {
        text: qsTrId("settings.overlayGroup.overlay")
    }

    SwitchRow {
        id: shown

        glyph: Theme.glyph.monitor
        title: qsTrId("settings.overlayGroup.showOverlay")
        sub: group.overlay.shown ? qsTrId("settings.overlayGroup.overEveryGameLaunchedFrom") : qsTrId("settings.overlayGroup.hiddenTheFrameRateLimit")
        checked: group.overlay.shown
        focused: group.focusAt === 0
        onToggled: value => group.set("shown", value)
    }

    InfoRow {
        indent: true
        title: qsTrId("settings.overlayGroup.shows")
        sub: group.presetLines[group.overlay.preset] ?? ""

        Segmented {
            id: preset

            label: qsTrId("settings.overlayGroup.overlayShows")
            options: [["fps", qsTrId("settings.overlayGroup.fps")], ["compact", qsTrId("settings.overlayGroup.compact")], ["detailed", qsTrId("settings.overlayGroup.detailed")]]
            current: group.overlay.preset
            available: group.overlay.shown
            focused: group.focusAt === 1
            onPicked: value => group.set("preset", value)
        }
    }

    InfoRow {
        indent: true
        title: qsTrId("settings.overlayGroup.position")
        sub: qsTrId("settings.overlayGroup.cornerOfTheGamesWindow")

        Segmented {
            id: position

            label: qsTrId("settings.overlayGroup.overlayPosition")
            options: [["top-left", qsTrId("settings.overlayGroup.topLeft")], ["top-right", qsTrId("settings.overlayGroup.topRight")], ["bottom-left", qsTrId("settings.overlayGroup.bottomLeft")], ["bottom-right", qsTrId("settings.overlayGroup.bottomRight")]]
            current: group.overlay.position
            available: group.overlay.shown
            focused: group.focusAt === 2
            onPicked: value => group.set("position", value)
        }
    }

    Hint {
        topPadding: 8
        text: qsTrId("settings.overlayGroup.inGameRightShiftF12")
    }
}
