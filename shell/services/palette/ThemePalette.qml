pragma Singleton

// The system palette and light or dark mode Isla owns (modules.isla.palette.enable): its source, the palette it gives, the apps it recolors.
import QtQuick
import Quickshell
import qs.services.state
import qs.services.theme
import "palettes.js" as Palettes

// Off by default: Noctalia still writes colors.json and the borders, and
// two writers must never run at once, so the writer runs only with
// ISLA_PALETTE_WRITER=1 (the Home Manager option sets it). Off, every
// setter here does nothing and the Appearance UI shows colors.json read
// only. The choices are state.json keys (IslaSettings' palette*); Theme
// keeps reading colors.json, which the writer rewrites, so the island
// follows like any other app. docs/themes.md, "Palette", is the guide.
Singleton {
    id: root

    readonly property bool writer: Quickshell.env("ISLA_PALETTE_WRITER") === "1"
    // The settings are read here, not through IslaState's properties: the
    // palette's keys are this service's own.
    readonly property var saved: IslaState.saved

    // The system's mode, which colors.json, GTK and the apps get.
    readonly property string mode: saved.paletteMode === "dark" ? "dark" : "light"
    readonly property string source: ["wallpaper", "builtin", "community", "custom"].includes(saved.paletteSource) ? saved.paletteSource : "community"
    readonly property string builtin: saved.paletteBuiltin
    readonly property string community: saved.paletteCommunity
    readonly property string scheme: ["tonal-spot", "vibrant", "monochrome"].includes(saved.paletteScheme) ? saved.paletteScheme : "tonal-spot"
    readonly property string image: saved.paletteImage

    // The apps recolored, in the settings' order, with their defaults.
    readonly property var targetIds: ["hyprland", "isla", "gtk", "ghostty", "qt", "btop", "kitty", "helix"]
    readonly property var defaultTargets: ({ hyprland: true, isla: true, gtk: true, ghostty: true, qt: false, btop: true, kitty: false, helix: false })
    readonly property var targets: {
        const out = {};
        const on = saved.paletteTargets ?? {};
        for (const id of targetIds)
            out[id] = typeof on[id] === "boolean" ? on[id] : defaultTargets[id];
        return out;
    }

    readonly property var builtinOptions: Palettes.builtins.map(b => [b.id, b.name])
    readonly property var communityOptions: communityCache.names.length > 0 ? communityCache.names : ["ADW"]

    // One mode of the chosen palette (palettes.js shape), null while it is
    // unknown: matugen running or failed, no file, no image.
    readonly property var roles: {
        let r = null;
        if (source === "builtin")
            r = Palettes.fromNoctalia(Palettes.builtin(builtin)[mode], mode);
        else if (source === "community")
            r = communityRoles();
        else if (source === "custom")
            r = custom.json ? Palettes.fromCustom(custom.json, mode) : null;
        else if (matugen.json)
            r = Palettes.fromMatugen(matugen.json, mode);
        return r && Palettes.problems(r).length === 0 ? r : null;
    }
    // Why there is no palette, "" when there is one.
    readonly property string problem: {
        if (roles)
            return "";
        if (source === "custom")
            return custom.problem || "palette.json misses colors: " + Palettes.problems(Palettes.fromCustom(custom.json ?? {}, mode)).join(", ");
        if (source === "wallpaper")
            return image === "" ? "No wallpaper yet: pick one and its colors follow" : matugen.problem;
        if (source === "community") {
            const json = communityCache.json;
            if (json && json[mode])
                return community + " misses colors: " + Palettes.problems(Palettes.fromNoctalia(json[mode], mode)).join(", ");
            if (json)
                return community + " has no " + mode + " palette";
            if (communityCache.missing)
                return community + " is not in Noctalia's cache";
        }
        return "";
    }
    readonly property bool loading: source === "wallpaper" && matugen.loading
    // Five colors of what is on screen: the palette while Isla writes it,
    // colors.json while Noctalia does.
    readonly property var swatches: {
        if (writer)
            return Palettes.swatches(roles);
        const p = ThemeRegistry.palette;
        return [p.primary, p.secondary, p.surface_container, p.surface, p.tertiary];
    }

    // Called once at start (shell.qml), so the writer runs from the first
    // frame, not from the first view that reads the palette.
    function start() {
        console.info("isla palette: " + (writer ? "Isla writes the palette" : "Noctalia owns the palette (modules.isla.palette.enable is off)"));
    }

    function communityRoles() {
        const json = communityCache.json;
        if (json && json[mode])
            return Palettes.fromNoctalia(json[mode], mode);
        // Without Noctalia's cache, the ported palette of that name.
        const own = Palettes.builtins.find(b => b.name === community);
        return own ? Palettes.fromNoctalia(own[mode], mode) : null;
    }

    // The one setter of the system's mode ("light" or "dark"); a schedule
    // (sunset) may call it later.
    // Noctalia, while it still runs, is told too, so its lock screen (its
    // own until slice 14) follows; a missing Noctalia is fine. Never from
    // isla-sandbox (ISLA_SANDBOX_OWNED), whose Noctalia is the live one.
    function setMode(value) {
        if (!writer || (value !== "light" && value !== "dark"))
            return;
        IslaState.setIslandPref("paletteMode", value);
        if (!Quickshell.env("ISLA_SANDBOX_OWNED"))
            Quickshell.execDetached(["sh", "-c", 'command -v noctalia >/dev/null && noctalia msg theme-mode-set "$1" >/dev/null 2>&1; exit 0', "sh", value]);
    }

    // Isla's palette applied again from the current state: GTK's
    // gtk-theme and color-scheme and Hyprland's borders (Noctalia's
    // `started` hook, after a Home Manager switch reset gtk-theme). False
    // when Isla does not write the palette or has none yet.
    function reapply() {
        return writer && paletteWriter.reapply();
    }

    // Super+Shift+T: the other mode, and the island with it when its
    // Appearance forces one.
    function toggle() {
        if (!writer) {
            console.info("isla palette: Noctalia owns the palette (modules.isla.palette.enable is off)");
            return;
        }
        const next = mode === "light" ? "dark" : "light";
        setMode(next);
        if (IslaState.appearance !== "auto")
            IslaState.setIslandPref("appearance", next);
    }

    // The Appearance row: Light and Dark set the system's mode too while
    // Isla owns it; Automatic leaves the island following it.
    function pickAppearance(value) {
        if (value !== "auto")
            setMode(value);
        IslaState.setIslandPref("appearance", value);
    }

    function set(key, value) {
        if (writer)
            IslaState.setIslandPref(key, value);
    }

    function setTarget(id, on) {
        const next = Object.assign({}, saved.paletteTargets ?? {});
        next[id] = on;
        set("paletteTargets", next);
    }

    readonly property string configDir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/isla"
    readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")

    CustomPalette {
        id: custom

        dir: root.configDir
        active: root.writer && root.source === "custom"
    }

    CommunityPalettes {
        id: communityCache

        dir: root.stateHome + "/noctalia/community-palettes"
        active: root.writer
        chosen: root.source === "community" ? root.community : ""
    }

    Matugen {
        id: matugen

        active: root.writer && root.source === "wallpaper"
        image: root.image
        scheme: root.scheme
    }

    PaletteWriter {
        id: paletteWriter

        enabled: root.writer && IslaState.file.settled
        roles: root.roles
        targets: root.targets
    }
}
