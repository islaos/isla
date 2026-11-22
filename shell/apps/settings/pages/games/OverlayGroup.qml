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
            fps: "Frame rate and frame time",
            compact: "One line: frame rate, CPU, GPU, memory and their temperatures",
            detailed: "Every core, GPU clocks and power, memory, a frame time graph"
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
        text: "Overlay"
    }

    SwitchRow {
        id: shown

        glyph: Theme.glyph.monitor
        title: "Show overlay"
        sub: group.overlay.shown ? "Over every game launched from Steam" : "Hidden; the frame rate limit still applies"
        checked: group.overlay.shown
        focused: group.focusAt === 0
        onToggled: value => group.set("shown", value)
    }

    InfoRow {
        indent: true
        title: "Shows"
        sub: group.presetLines[group.overlay.preset] ?? ""

        Segmented {
            id: preset

            label: "Overlay shows"
            options: [["fps", "FPS"], ["compact", "Compact"], ["detailed", "Detailed"]]
            current: group.overlay.preset
            available: group.overlay.shown
            focused: group.focusAt === 1
            onPicked: value => group.set("preset", value)
        }
    }

    InfoRow {
        indent: true
        title: "Position"
        sub: "Corner of the game's window"

        Segmented {
            id: position

            label: "Overlay position"
            options: [["top-left", "Top left"], ["top-right", "Top right"], ["bottom-left", "Bottom left"], ["bottom-right", "Bottom right"]]
            current: group.overlay.position
            available: group.overlay.shown
            focused: group.focusAt === 2
            onPicked: value => group.set("position", value)
        }
    }

    Hint {
        topPadding: 8
        text: "In game, Right Shift+F12 hides and shows the overlay, and Left Shift+F1 turns the frame rate limit off and on. Changes here reach running games at once, for games launched from Steam."
    }
}
