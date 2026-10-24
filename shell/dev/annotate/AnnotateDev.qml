// Dev only: Annotate's pointer to pixel latency while drawing (isladevannotate), for tools/perf/ink-latency.sh.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.annotate

// `measure true` stamps every pointer event the drawing takes until
// `measure false`; `latency` returns the figures since the last call as
// JSON (InkLatency: from the event's arrival and from the compositor's
// event time to the swap of the frame that drew it, in ms), or {} with no
// session open.
Scope {
    IpcHandler {
        target: "isladevannotate"

        function measure(on: bool): void {
            Annotate.measure = on;
        }

        function latency(): string {
            const probe = Annotate.probe;
            return JSON.stringify(probe ? probe.latency() : {});
        }
    }
}
