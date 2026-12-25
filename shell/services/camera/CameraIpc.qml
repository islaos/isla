// The floating camera's IPC target `isla-camera`: toggle (Super+Alt+C), open, close, set one of its settings, and status.
import QtQuick
import Quickshell.Io

// `qs -c isla ipc call isla-camera toggle`; `set shape wide`, `set size
// 320`, `set mirror off` and so on take camera.js's settings by name and
// print "ok", or what is wrong. `status` is the state and the settings as
// JSON, never anything of the picture. ShellIpcs creates it.
IpcHandler {
    target: "isla-camera"

    function toggle(): void {
        FloatingCamera.toggle();
    }

    function open(): void {
        FloatingCamera.show();
    }

    function close(): void {
        FloatingCamera.hide();
    }

    function set(key: string, value: string): string {
        const known = FloatingCamera.settings[key];
        if (known === undefined || key === "place")
            return "unknown setting"; // i18n: not text
        const typed = typeof known === "number" ? Number(value || NaN) : typeof known === "boolean" ? ["on", "true", "1"].includes(value) : value; // i18n: not text
        return FloatingCamera.set(key, typed) ? "ok" : "bad value"; // i18n: not text
    }

    function status(): string {
        const c = FloatingCamera;
        return JSON.stringify({
            open: c.open,
            live: c.live,
            problem: c.problem,
            settings: c.settings
        });
    }
}
