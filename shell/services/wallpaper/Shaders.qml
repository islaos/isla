pragma Singleton

// The built-in shader wallpapers: their names, titles and colors in light and dark, and their sources ("shader:<name>").
import QtQuick
import Quickshell
import "shader-presets.js" as Presets

// The presets are in shader-presets.js.
Singleton {
    id: root

    readonly property var list: Presets.list

    // "shader:drift" names "drift"; anything else, or a name not in the
    // list, is "".
    function nameOf(source) {
        const s = String(source ?? "");
        const name = s.startsWith("shader:") ? s.slice(7) : "";
        return list.some(e => e.name === name) ? name : "";
    }

    function find(name) {
        return list.find(e => e.name === name) ?? null;
    }

    function colors(name, dark) {
        const e = find(name);
        return e ? (dark ? e.dark : e.light) : ["black", "black", "black", "black"]; // i18n: not text
    }

    function title(source) {
        return find(nameOf(source))?.title ?? "";
    }

    // The compiled shader in Isla.Wallpaper's resources.
    function url(name) {
        return "qrc:/isla/wallpaper/shaders/" + name + ".frag.qsb";
    }

    // What a poster depends on: the shader, the mode and the pixel size.
    // Bump the trailing version when a shader's look changes.
    function posterKey(name, dark, size) {
        return ["shader", name, dark ? "dark" : "light", size.width + "x" + size.height, "1"].join(":"); // i18n: not text
    }
}
