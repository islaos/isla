pragma ComponentBehavior: Bound

// The four corners around a region being recorded, while one records on a monitor that is there (MarksWindow).
import QtQuick
import Quickshell
import qs.services.recorder

// The region comes from the recorder's state ("WxH+X+Y" in layout
// coordinates); a monitor recording has none.
Scope {
    id: marks

    readonly property var parts: {
        const m = /^(\d+)x(\d+)\+(-?\d+)\+(-?\d+)$/.exec(Recorder.info?.target ?? "");
        return m && Recorder.info.region ? m.slice(1).map(Number) : null;
    }
    readonly property var screen: parts ? Quickshell.screens.find(s => s.name === Recorder.info.monitor) ?? null : null

    LazyLoader {
        active: marks.screen !== null

        MarksWindow {
            screen: marks.screen
            region: marks.parts
        }
    }
}
