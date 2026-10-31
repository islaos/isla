// Dev IPC for moving wallpapers (isladevwallpaper): each output's pause reason and the signals behind it, its shader's step rate, its video's player state, and the poster, as JSON.
import QtQuick
import Quickshell.Io
import qs.services.wallpaper

// For the sandbox's pause checks (docs/sandbox.md, "Moving wallpapers"):
//   state()       {"watching", "stopped", "signals": {gameWindow, locked,
//                 powerSaver, monitorsOff, forcedOff}, "outputs": {DP-2:
//                 {reason, playing, motion, still, fps, covered,
//                 fullscreen, layer: {slots: [{..., video: {status,
//                 error, fps, decoder, hasFrame}}]}}}}
//   reason(o)     the reason on output `o` alone ("" plays)
//   monitorsOff() as Isla's Turn off monitors marks it, without DPMS (the
//                 sandbox's outputs have none); input a second later, or
//                 monitorsOn(), clears it
//   rate(r)       the shaders' frame rate: "24", "30", "60" or "display"
//   speed(s)      the shaders' speed: "1", "2", "4" or "8"
//   behind(on)    Pause behind windows "1" or "0"
//   decoder(d)    the videos' decoder: "auto", "gpu" or "cpu"
//   cap(on)       Limit to 30 fps "1" or "0"
//   race(shader, rate, path, o) setMotion, setShaderRate and set in one turn
IpcHandler {
    target: "isladevwallpaper"

    function outputState(name: string): var {
        const layer = Wallpaper.layers[name];
        const m = WallpaperActivity.monitor(name);
        return {
            reason: WallpaperActivity.reason(name),
            playing: WallpaperActivity.playing(name),
            motion: Wallpaper.motionFor(name),
            still: Wallpaper.pathFor(name),
            fps: layer ? layer.fps : 0,
            covered: WallpaperActivity.covered(name),
            fullscreen: !!m?.activeWorkspace?.hasFullscreen,
            layer: layer ? {
                source: layer.source,
                front: layer.front,
                slots: layer.slots.map(s => ({
                            source: s.source,
                            ready: s.ready,
                            opacity: s.opacity,
                            status: s.fx ? s.fx.status : -1,
                            shader: s.fx ? String(s.fx.fragmentShader) : "",
                            video: s.movie ? {
                                status: s.movie.status,
                                error: s.movie.error,
                                fps: s.movie.fps,
                                decoder: s.movie.decoderUsed,
                                hasFrame: s.movie.hasFrame
                            } : null
                        }))
            } : null
        };
    }

    function state(): string {
        const outputs = {};
        for (const name of Wallpaper.outputs)
            outputs[name] = outputState(name);
        return JSON.stringify({
            watching: WallpaperActivity.watching,
            stopped: WallpaperActivity.stopped,
            signals: {
                gameWindow: WallpaperActivity.gameWindow,
                locked: WallpaperActivity.locked,
                powerSaver: WallpaperActivity.powerSaver,
                monitorsOff: WallpaperActivity.monitorsOff,
                forcedOff: WallpaperActivity.forcedOff
            },
            outputs: outputs
        });
    }

    function reason(output: string): string {
        return WallpaperActivity.reason(output);
    }

    function monitorsOff(): string {
        WallpaperActivity.forcedOff = true;
        return "ok";
    }

    function monitorsOn(): string {
        WallpaperActivity.forcedOff = false;
        return "ok";
    }

    // The shaders' frame rate: "24", "30", "60" or "display".
    function rate(r: string): string {
        Wallpaper.setShaderRate(r === "display" ? r : Number(r));
        return "ok";
    }

    // The shaders' speed: "1", "2", "4" or "8".
    function speed(s: string): string {
        Wallpaper.setShaderSpeed(Number(s));
        return "ok";
    }

    // A shader, a frame rate and an image pick in one event turn, as the
    // state race test fires them ("ok"); the state shows what survived.
    function race(shader: string, rate: string, path: string, output: string): string {
        Wallpaper.setMotion("shader:" + shader, "");
        Wallpaper.setShaderRate(rate === "display" ? rate : Number(rate));
        Wallpaper.set(path, output);
        return "ok";
    }

    function decoder(d: string): string {
        Videos.setDecoder(d);
        return Videos.decoder;
    }

    function cap(on: string): string {
        Videos.setCap30(on === "1");
        return "ok";
    }

    // Pause behind windows on ("1") or off, as its switch sets it.
    function behind(on: string): string {
        Wallpaper.setPauseBehindWindows(on === "1");
        return "ok";
    }
}
