// The `isla-wallpaper` IPC target: the Wallpaper page (Super+Shift+W), setting an output's image or shader, next, previous and random, pausing and playing a moving wallpaper.
import QtQuick
import Quickshell.Io
import qs.services.island
import qs.services.wallpaper
import qs.wallpaper.shader

// `qs -c isla ipc call isla-wallpaper next DP-2`. `output` "" is every
// output. The changes do nothing while Isla's wallpaper is off
// (Wallpaper.enabled false); the reply says so. `shader drift DP-2` puts
// a built-in shader there (Shaders' names); `pause` and `play` hold or
// let go of a moving wallpaper by hand, until the next start. status
// adds each output's moving source and its pause reason.
IpcHandler {
    target: "isla-wallpaper"

    function reply(): string {
        return Wallpaper.enabled ? "ok" : "off: Isla's wallpaper is off (modules.isla.wallpaper.enable)";
    }

    // "" when `output` is every output or a connected one, else the error.
    function unknown(output: string): string {
        return output === "" || Wallpaper.outputs.includes(output) ? "" : "no output " + output + " (connected: " + Wallpaper.outputs.join(", ") + ")";
    }

    // The Control center's Wallpaper page on the focused monitor.
    function open(): void {
        ControlCenter.open(Decks.focused(), "wallpaper");
    }

    function set(path: string, output: string): string {
        if (unknown(output) !== "")
            return unknown(output);
        Wallpaper.set(path, output);
        return reply();
    }

    function next(output: string): string {
        if (unknown(output) !== "")
            return unknown(output);
        Wallpaper.next(output);
        return reply();
    }

    function previous(output: string): string {
        if (unknown(output) !== "")
            return unknown(output);
        Wallpaper.previous(output);
        return reply();
    }

    function random(output: string): string {
        if (unknown(output) !== "")
            return unknown(output);
        Wallpaper.random(output);
        return reply();
    }

    function status(): string {
        const out = {
            enabled: Wallpaper.enabled,
            dir: Wallpaper.dir,
            images: Wallpaper.images.length
        };
        out.motion = {};
        out.paused = {};
        for (const name of Wallpaper.outputs) {
            out[name] = Wallpaper.pathFor(name);
            out.motion[name] = Wallpaper.motionFor(name)?.source ?? "";
            out.paused[name] = WallpaperActivity.reason(name);
        }
        return JSON.stringify(out);
    }

    function shader(name: string, output: string): string {
        if (unknown(output) !== "")
            return unknown(output);
        if (Shaders.nameOf("shader:" + name) === "")
            return "no shader " + name + " (built in: " + Shaders.list.map(s => s.name).join(", ") + ")";
        if (!ShaderKit.ok)
            return "off: Isla.Wallpaper did not load, so shaders are off";
        Wallpaper.setMotion("shader:" + name, output);
        return reply();
    }

    function pause(output: string): string {
        if (unknown(output) !== "")
            return unknown(output);
        WallpaperActivity.hold(true, output);
        return reply();
    }

    function play(output: string): string {
        if (unknown(output) !== "")
            return unknown(output);
        WallpaperActivity.hold(false, output);
        return reply();
    }
}
