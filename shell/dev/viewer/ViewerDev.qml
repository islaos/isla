// Dev only: Isla Viewer's numbers for the sandbox's perf runs (isladevviewer): the current item's status, place, zoom, time to first picture, and a video's position, sound offset and underruns.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.apps.viewer

// `stats` returns JSON; with the viewer closed the item facts are empty.
// The integrator counts the player processes with pgrep itself, and real
// keys and pointer drive the rest.
Scope {
    id: dev

    function zoomOf(port) {
        const on = port !== null && !Viewer.video;
        return {
            zoomPercent: on ? port.zoomPercent : 0,
            fitted: on ? port.fitted : false
        };
    }

    function soundOf(video) {
        return {
            positionMs: video ? video.positionMs : 0,
            audioUnderruns: video ? video.audioUnderruns : 0
        };
    }

    IpcHandler {
        target: "isladevviewer"

        function stats(): string {
            const frame = Viewer.frame;
            const media = frame ? (Viewer.video ? frame.video : frame.picture) : null;
            return JSON.stringify(Object.assign({
                status: media ? media.status : "",
                index: Viewer.index,
                count: Viewer.entries.length,
                startMs: media ? media.startMs : 0
            }, dev.zoomOf(frame?.port ?? null), dev.soundOf(frame?.video ?? null)));
        }
    }
}
