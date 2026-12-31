// The screen recorder glance: live only while a recording runs, the dot, elapsed time, what it records and Stop in the pill, the dot and time in a bubble and on the hub.
import QtQuick
import qs.glances.kit
import "../../services/i18n/emphasis.js" as Emphasis
import qs.services.recorder
import qs.services.state

// Live at rank 25 (under a call, over a meeting) while Recorder records,
// so the resting pill shows it; never in IslaState.glanceNames, so edit
// mode never lists it. No card: a click on the row (not its stop button)
// opens its quick actions, whose one row stops and saves.
GlanceDef {
    name: "recorder" // i18n: not text
    label: qsTrId("glances.recorderGlance.screenRecorder")
    glyph: Theme.glyph.recordCircle
    available: Recorder.recording
    liveRank: Recorder.recording ? 25 : 0
    row: Component {
        RecorderRow {}
    }
    mini: Component {
        RecorderMini {}
    }

    function menuHead(entry) {
        return Object.assign({
            glyph: Theme.glyph.recordCircle
        }, Emphasis.split(qsTrId("glances.recorderGlance.recording"), [Recorder.line]));
    }

    function actions(entry) {
        if (Recorder.phase !== "recording")
            return [];
        return [
            {
                label: qsTrId("glances.recorderGlance.stopAndSave"),
                glyph: Theme.glyph.stop,
                run: () => Recorder.stop()
            }
        ];
    }

    function activate(deck, entry) {
        if (Recorder.phase === "recording")
            deck.menu.show(entry.key, "pill", "pointer");
        return true;
    }
}
