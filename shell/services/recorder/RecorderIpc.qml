// The screen recorder's IPC target `isla-recorder`: start a region or the focused monitor, with or without the microphone, stop, toggle (the binds) and status.
import QtQuick
import Quickshell
import Quickshell.Io

// `qs -c isla ipc call isla-recorder start region mic` (what: "region" or
// "monitor", mic: "mic" or anything else for none) returns before the
// selection ends; `stop` saves; `toggle` stops a recording, else starts
// one (modules/hyprland.conf: Super+Shift+R a region, Super+Alt+R the
// monitor); `status` is "idle", "picking", "starting", or "recording" (and
// "stopping") followed by the elapsed seconds, the monitor, region or
// monitor, mic or no mic, and the file. shell.qml creates it.
Scope {
    IpcHandler {
        target: "isla-recorder"

        function start(what: string, mic: string): string {
            return Recorder.start(what === "region" ? "region" : "monitor", mic === "mic") ? "ok" : "busy";
        }

        function stop(): void {
            Recorder.stop();
        }

        function toggle(what: string, mic: string): void {
            Recorder.toggle(what === "region" ? "region" : "monitor", mic === "mic");
        }

        function status(): string {
            const i = Recorder.info;
            if (!Recorder.recording || !i)
                return Recorder.phase;
            const seconds = Math.round((Date.now() - i.started) / 1000);
            return [Recorder.phase, seconds, i.monitor, i.region ? "region" : "monitor", i.mic ? "mic" : "no mic", i.file].join("\t");
        }
    }
}
