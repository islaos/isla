pragma Singleton

// The built-in shader wallpapers: their names, titles and colors in light and dark, and their sources ("shader:<name>").
import QtQuick
import Quickshell

// Each shader is a .qsb inside Isla.Wallpaper (packages/isla-native/
// wallpaper/shaders), drawn from four colors. The colors are presets, one
// set for light and one for dark, chosen to sit with the ADW palette, and
// never the live palette: a shader's poster becomes matugen's image, so
// colors taken from the palette would feed back into the palette.
Singleton {
    id: root

    readonly property var list: [
        {
            name: "drift",
            title: "Drift",
            light: ["#edf0f7", "#b4cff2", "#d9c6ef", "#f5d9bb"],
            dark: ["#0b0f17", "#22487a", "#432f78", "#1d5a66"]
        },
        {
            name: "aurora",
            title: "Aurora",
            light: ["#f2f4f9", "#a6d8c4", "#b6c6f0", "#e8cbe4"],
            dark: ["#060a13", "#1e8c6c", "#2a52a3", "#5a2d79"]
        },
        {
            name: "mesh",
            title: "Mesh",
            light: ["#d6e4fa", "#f6dbe6", "#dcf0e4", "#f3e9cf"],
            dark: ["#15223e", "#3a1e3c", "#11322d", "#2a2240"]
        },
        {
            name: "tide",
            title: "Tide",
            light: ["#c9dcf1", "#f6f7fa", "#b4cfec", "#6c8cb0"],
            dark: ["#0a1424", "#1b2541", "#21406a", "#5b7dac"]
        }
    ]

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
        return e ? (dark ? e.dark : e.light) : ["black", "black", "black", "black"];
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
        return ["shader", name, dark ? "dark" : "light", size.width + "x" + size.height, "1"].join(":");
    }
}
