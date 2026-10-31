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
            name: "tide",
            title: "Tide",
            light: ["#c9dcf1", "#f6f7fa", "#b4cfec", "#6c8cb0"],
            dark: ["#0a1424", "#1b2541", "#21406a", "#5b7dac"]
        },
        {
            name: "isobar",
            title: "Isobar",
            light: ["#f5f7f6", "#e3ecea", "#c8dcd8", "#3f6f6b"],
            dark: ["#0a1517", "#11252a", "#1d3e44", "#7fb3ae"]
        },
        {
            name: "gale",
            title: "Gale",
            light: ["#f5f5f2", "#e6e6df", "#d3d4ca", "#3c434b"],
            dark: ["#0b1015", "#121a21", "#1d2a34", "#cfc8b6"]
        },
        {
            name: "relief",
            title: "Relief",
            light: ["#bccdb5", "#f8f9f6", "#c8d7c1", "#6a876c"],
            dark: ["#0b1a13", "#9fb3a6", "#2f5240", "#c8dccb"]
        },
        {
            name: "papercut",
            title: "Papercut",
            light: ["#f6f5f2", "#c9c3ba", "#e4e0d9", "#38322c"],
            dark: ["#0f1015", "#514e5c", "#262530", "#000000"]
        },
        {
            name: "agate",
            title: "Agate",
            light: ["#f8f6f3", "#ecdfd3", "#d8bca4", "#94573a"],
            dark: ["#140f0c", "#231914", "#4a2f22", "#d29a74"]
        },
        {
            name: "halftone",
            title: "Halftone",
            light: ["#f6f7f3", "#a6bd9e", "#b3cbc6", "#56745a"],
            dark: ["#0d130f", "#3b5642", "#2c4b48", "#93b38f"]
        },
        {
            name: "reeded",
            title: "Reeded",
            light: ["#f7f5f8", "#ddd6ec", "#f0c6d2", "#ffffff"],
            dark: ["#110b17", "#3d2f66", "#a5587a", "#ead0dc"]
        },
        {
            name: "range",
            title: "Range",
            light: ["#f5f7f3", "#dde6dc", "#a9bea9", "#5f7a66"],
            dark: ["#0c1816", "#5e8274", "#2c483e", "#060c0b"]
        },
        {
            name: "dune",
            title: "Dune",
            light: ["#eef2f6", "#f3e8da", "#e1c6a2", "#bf8c66"],
            dark: ["#110f1a", "#6e4c4a", "#46302f", "#1a1317"]
        },
        {
            name: "swell",
            title: "Swell",
            light: ["#f4f7f6", "#d3e3e2", "#8fb2b4", "#fbfcfb"],
            dark: ["#091317", "#1f474e", "#0b2128", "#8db5b1"]
        },
        {
            name: "dusk",
            title: "Dusk",
            light: ["#f6f3f6", "#ead9e1", "#d8a7b1", "#c46f69"],
            dark: ["#110c19", "#3a2443", "#8a4c62", "#e3a283"]
        },
        {
            name: "orbit",
            title: "Orbit",
            light: ["#e9eff0", "#f8fafa", "#2f6d70", "#86a4a6"],
            dark: ["#071016", "#10222a", "#7cc0b8", "#3f6f74"]
        },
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
