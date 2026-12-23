// The screen recorder's IPC target `isla-recorder`: start a region or the focused monitor with an audio choice, stop, toggle (the binds) and status.
import QtQuick
import Quickshell
import Quickshell.Io

// `qs -c isla ipc call isla-recorder start region system` (what: "region"
// or "monitor"; audio: "none", "mic", "system" (what the speakers play),
// "both", or "last", the remembered one; anything else is none) returns
// before the selection ends; `stop` saves; `toggle` stops a recording,
// else starts one (modules/hyprland.lua: Super+Shift+R a region,
// Super+Alt+R the monitor, both with "last"); `status` is "idle",
// "picking", "starting", or "recording" (and "stopping") followed by the
// elapsed seconds, the monitor, region or monitor, the audio and the
// file. shell.qml creates it.
Scope {
    IpcHandler {
        target: "isla-recorder"

        function start(what: string, audio: string): string {
            return Recorder.start(what === "region" ? "region" : "monitor", audio) ? "ok" : "busy"; // i18n: not text
        }

        function stop(): void {
            Recorder.stop();
        }

        function toggle(what: string, audio: string): void {
            Recorder.toggle(what === "region" ? "region" : "monitor", audio);
        }

        function status(): string {
            const i = Recorder.info;
            if (!Recorder.recording || !i)
                return Recorder.phase;
            const seconds = Math.round((Date.now() - i.started) / 1000);
            return [Recorder.phase, seconds, i.monitor, i.region ? "region" : "monitor", i.audio, i.file].join("\t"); // i18n: not text
        }
    }
}
