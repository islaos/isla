// The `isla-theme` IPC target: light and dark (Super+Shift+T), the palette's source and image, and the Appearance page.
import QtQuick
import Quickshell.Io
import qs.services.island
import qs.services.palette

// `qs -c isla ipc call isla-theme toggle`. The palette calls do nothing
// while Noctalia owns the palette (ThemePalette.writer off); `status` says so.
IpcHandler {
    target: "isla-theme"

    // The other mode, GTK and the recolored apps with it.
    function toggle(): string {
        ThemePalette.toggle();
        return ThemePalette.writer ? ThemePalette.mode : "off: Noctalia owns the palette";
    }

    // GTK, color-scheme and the borders again from the current state
    // (Noctalia's `started` hook, after a switch reset gtk-theme).
    function reapply(): string {
        if (!ThemePalette.writer)
            return "off: Noctalia owns the palette";
        return ThemePalette.reapply() ? "ok" : "no palette yet";
    }

    function mode(value: string): string {
        if (value !== "light" && value !== "dark")
            return "mode is light or dark";
        ThemePalette.setMode(value);
        return ThemePalette.writer ? "ok" : "off: Noctalia owns the palette";
    }

    // "wallpaper", "builtin", "community" or "custom".
    function source(value: string): string {
        if (!["wallpaper", "builtin", "community", "custom"].includes(value))
            return "source is wallpaper, builtin, community or custom";
        ThemePalette.set("paletteSource", value);
        return ThemePalette.writer ? "ok" : "off: Noctalia owns the palette";
    }

    // The image the "wallpaper" source generates from.
    function image(path: string): string {
        ThemePalette.set("paletteImage", path);
        return ThemePalette.writer ? "ok" : "off: Noctalia owns the palette";
    }

    // The Control center's Appearance page on the focused monitor.
    function open(): void {
        ControlCenter.open(Decks.focused(), "appearance");
    }

    function status(): string {
        return JSON.stringify({
            writer: ThemePalette.writer,
            mode: ThemePalette.mode,
            source: ThemePalette.source,
            loading: ThemePalette.loading,
            problem: ThemePalette.problem,
            swatches: ThemePalette.swatches
        });
    }
}
