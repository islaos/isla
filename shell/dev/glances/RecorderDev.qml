// Dev IPC for the recorder glances: a fake recording and its end note, with nothing recorded (isladevrecorder record, saved, failed).
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.island
import qs.services.recorder

Scope {
    id: dev

    IpcHandler {
        target: "isladevrecorder"

        function record(monitor: string): string {
            Recorder.info = {
                file: "/tmp/isla-fake.mp4",
                monitor: monitor,
                region: true,
                target: "",
                audio: "both",
                started: Date.now()
            };
            Recorder.phase = "recording";
            for (const d of Decks.all)
                if (d.temps.passive)
                    d.home.rest();
            return "ok";
        }
        function saved(): string {
            return dev.end({
                saved: true,
                early: false,
                file: "/tmp/isla-fake.mp4"
            });
        }
        function failed(): string {
            return dev.end({
                saved: false,
                error: "The recording ended"
            });
        }
    }

    function end(data: var): string {
        Recorder.info = null;
        Recorder.phase = "idle";
        RecordNotes.show(data);
        return "ok";
    }
}
