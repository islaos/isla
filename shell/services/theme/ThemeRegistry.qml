pragma Singleton

// Every theme Isla knows: the built-ins on the live palette plus the user's files in ~/.config/isla/themes, hot reloaded.

import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import qs.services.core
import "builtins.js" as Builtins
import "color.js" as Color
import "resolve.js" as Resolve

// Theme reads the active theme's tokens from here (resolve) and the island
// settings list the themes per variant (options). The palette file
// (colors.json, which the palette writer rewrites on Super+Shift+T) and every theme
// file are watched: an edit applies on save. docs/themes.md is the format.
Singleton {
    id: root

    readonly property string configDir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/isla"
    readonly property string colorsPath: Quickshell.env("ISLA_COLORS") || configDir + "/colors.json"
    readonly property string themesDir: configDir + "/themes"

    readonly property ThemeColors palette: ThemeColors {}
    // Whether colors.json loaded: Automatic follows its `mode`, else the
    // desktop's color-scheme (SystemScheme).
    property bool paletteLoaded: false

    // The palette as a plain object, so the themes rebuild when any role
    // of it changes.
    readonly property var paletteRoles: ({
            mode: palette.mode,
            primary: palette.primary,
            on_primary: palette.on_primary,
            secondary: palette.secondary,
            tertiary: palette.tertiary,
            surface: palette.surface,
            surface_container: palette.surface_container,
            surface_container_high: palette.surface_container_high,
            on_surface: palette.on_surface,
            on_surface_variant: palette.on_surface_variant,
            outline: palette.outline,
            error: palette.error
        })

    // File name to its text, for every theme file that loaded.
    readonly property var texts: {
        const out = {};
        for (let i = 0; i < themeFiles.count; i++) {
            const file = themeFiles.objectAt(i) as ThemeFile;
            if (file && file.content !== "")
                out[file.fileName] = file.content;
        }
        return out;
    }

    // Built-ins first, then the user's themes by file name.
    readonly property var entries: {
        const out = Builtins.all(paletteRoles);
        const names = Object.keys(texts).sort();
        for (const name of names) {
            const errors = [];
            const entry = Resolve.parseFile(name, texts[name], errors);
            report(name, errors);
            if (entry)
                out.push(entry);
        }
        return out;
    }

    // The theme `id` of `variant` resolved to its tokens: {id, name,
    // variant, tokens} with tokens as Qt color strings. An unknown id falls
    // back to the built-in of that variant.
    function resolve(id, variant) {
        let entry = Resolve.find(entries, id, variant);
        if (!entry || (entry.variant && entry.variant !== variant && !entry.extends))
            entry = Resolve.find(entries, variant === "light" ? "light" : "dark", variant);
        const errors = [];
        const resolved = Resolve.resolve(entries, entry, paletteRoles, errors);
        if (entry.file)
            report(entry.file, errors.concat(Resolve.corrections(entry, paletteRoles, resolved)));
        const tokens = {};
        for (const [name, c] of Object.entries(resolved.tokens))
            tokens[name] = Color.qt(c);
        return {
            id: entry.id,
            name: entry.name,
            variant: resolved.variant,
            tokens: tokens
        };
    }

    // The themes the settings offer for `variant`: {id, name, swatch:
    // [sheet, raised, ink, accent]}. User themes without a variant of their
    // own take their parent's.
    function options(variant) {
        const out = [];
        for (const entry of entries) {
            const resolved = resolve(entry.id, variant);
            if (resolved.id !== entry.id || resolved.variant !== variant || out.some(o => o.id === entry.id))
                continue;
            const t = resolved.tokens;
            out.push({
                id: entry.id,
                name: entry.name,
                swatch: [t.sheet, t.raised, t.ink, t.accent]
            });
        }
        return out;
    }

    // Logs a file's problems once per distinct set, so a broken file does
    // not flood the log on every palette change.
    property var reported: ({})

    function report(file, errors) {
        const key = errors.join("\n");
        if (reported[file] === key)
            return;
        reported[file] = key;
        for (const line of errors)
            console.warn("isla theme:", line);
    }

    // Opens the themes folder in the file manager, creating it first.
    function openFolder() {
        AppLaunch.run(["sh", "-c", 'mkdir -p "$1" && exec xdg-open "$1"', "sh", themesDir]);
    }

    FileView {
        path: root.colorsPath
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.paletteLoaded = true
        onLoadFailed: root.paletteLoaded = false

        adapter: root.palette
    }

    // FolderListModel lists the working directory while its folder is
    // unset or missing, and never notices one created later, so the folder
    // is made first (an empty ~/.config/isla/themes) and watched after;
    // the model only goes to the Instantiator once it points there.
    Process {
        running: true
        command: ["mkdir", "-p", root.themesDir]
        onExited: folder.folder = "file://" + root.themesDir
    }

    FolderListModel {
        id: folder

        readonly property bool ready: String(folder.folder) === "file://" + root.themesDir

        nameFilters: ["*.json"]
        showDirs: false
        showHidden: false
    }

    Instantiator {
        id: themeFiles

        model: folder.ready ? folder : null

        delegate: ThemeFile {}
    }
}
