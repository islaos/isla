// The `isla-theme` IPC target: light and dark (Super+Shift+T), the palette's source and image, and the Settings app's Appearance.
import QtQuick
import Quickshell.Io
import qs.services.palette
import qs.services.state

// `qs -c isla ipc call isla-theme toggle`. The palette calls do nothing
// while the palette writer is off (ThemePalette.writer); `status` says so.
IpcHandler {
    target: "isla-theme"

    // The other mode, GTK and the recolored apps with it.
    function toggle(): string {
        ThemePalette.toggle();
        return ThemePalette.writer ? ThemePalette.mode : "off: the palette writer is off"; // i18n: not text
    }

    // GTK, color-scheme and the borders again from the current state
    // (after a switch reset gtk-theme).
    function reapply(): string {
        if (!ThemePalette.writer)
            return "off: the palette writer is off"; // i18n: not text
        return ThemePalette.reapply() ? "ok" : "no palette yet"; // i18n: not text
    }

    function mode(value: string): string {
        if (value !== "light" && value !== "dark")
            return "mode is light or dark"; // i18n: not text
        ThemePalette.setMode(value);
        return ThemePalette.writer ? "ok" : "off: the palette writer is off"; // i18n: not text
    }

    // "wallpaper", "builtin" or "custom".
    function source(value: string): string {
        if (!["wallpaper", "builtin", "custom"].includes(value))
            return "source is wallpaper, builtin or custom"; // i18n: not text
        ThemePalette.set("paletteSource", value);
        return ThemePalette.writer ? "ok" : "off: the palette writer is off"; // i18n: not text
    }

    // The image the "wallpaper" source generates from.
    function image(path: string): string {
        ThemePalette.set("paletteImage", path);
        return ThemePalette.writer ? "ok" : "off: the palette writer is off"; // i18n: not text
    }

    // The Settings app's Appearance on the focused monitor.
    function open(): void {
        SettingsApp.open("", "appearance");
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
