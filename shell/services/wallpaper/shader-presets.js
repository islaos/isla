// The built-in shader wallpapers' presets: name, title and the four colors of the light and the dark set.
.pragma library

// Each shader is a .qsb inside Isla.Wallpaper (packages/isla-native/
// wallpaper/shaders), drawn from four colors. The colors are presets, one
// set for light and one for dark, chosen to sit with the ADW palette, and
// never the live palette: a shader's poster becomes matugen's image, so
// colors taken from the palette would feed back into the palette.
var list = [
    {
        name: "tide", // i18n: not text
        title: "Tide", // i18n: not text
        light: ["#c9dcf1", "#f6f7fa", "#b4cfec", "#6c8cb0"],
        dark: ["#0a1424", "#1b2541", "#21406a", "#5b7dac"],
    },
    {
        name: "isobar", // i18n: not text
        title: "Isobar", // i18n: not text
        light: ["#f5f7f6", "#e3ecea", "#c8dcd8", "#3f6f6b"],
        dark: ["#0a1517", "#11252a", "#1d3e44", "#7fb3ae"],
    },
    {
        name: "gale", // i18n: not text
        title: "Gale", // i18n: not text
        light: ["#f5f5f2", "#e6e6df", "#d3d4ca", "#3c434b"],
        dark: ["#0b1015", "#121a21", "#1d2a34", "#cfc8b6"],
    },
    {
        name: "relief", // i18n: not text
        title: "Relief", // i18n: not text
        light: ["#bccdb5", "#f8f9f6", "#c8d7c1", "#6a876c"],
        dark: ["#0b1a13", "#9fb3a6", "#2f5240", "#c8dccb"],
    },
    {
        name: "papercut", // i18n: not text
        title: "Papercut", // i18n: not text
        light: ["#f6f5f2", "#c9c3ba", "#e4e0d9", "#38322c"],
        dark: ["#0f1015", "#514e5c", "#262530", "#000000"],
    },
    {
        name: "agate", // i18n: not text
        title: "Agate", // i18n: not text
        light: ["#f8f6f3", "#ecdfd3", "#d8bca4", "#94573a"],
        dark: ["#140f0c", "#231914", "#4a2f22", "#d29a74"],
    },
    {
        name: "halftone", // i18n: not text
        title: "Halftone", // i18n: not text
        light: ["#f6f7f3", "#a6bd9e", "#b3cbc6", "#56745a"],
        dark: ["#0d130f", "#3b5642", "#2c4b48", "#93b38f"],
    },
    {
        name: "reeded", // i18n: not text
        title: "Reeded", // i18n: not text
        light: ["#f7f5f8", "#ddd6ec", "#f0c6d2", "#ffffff"],
        dark: ["#110b17", "#3d2f66", "#a5587a", "#ead0dc"],
    },
    {
        name: "range", // i18n: not text
        title: "Range", // i18n: not text
        light: ["#f5f7f3", "#dde6dc", "#a9bea9", "#5f7a66"],
        dark: ["#0c1816", "#5e8274", "#2c483e", "#060c0b"],
    },
    {
        name: "dune", // i18n: not text
        title: "Dune", // i18n: not text
        light: ["#eef2f6", "#f3e8da", "#e1c6a2", "#bf8c66"],
        dark: ["#110f1a", "#6e4c4a", "#46302f", "#1a1317"],
    },
    {
        name: "swell", // i18n: not text
        title: "Swell", // i18n: not text
        light: ["#f4f7f6", "#d3e3e2", "#8fb2b4", "#fbfcfb"],
        dark: ["#091317", "#1f474e", "#0b2128", "#8db5b1"],
    },
    {
        name: "dusk", // i18n: not text
        title: "Dusk", // i18n: not text
        light: ["#f6f3f6", "#ead9e1", "#d8a7b1", "#c46f69"],
        dark: ["#110c19", "#3a2443", "#8a4c62", "#e3a283"],
    },
    {
        name: "orbit", // i18n: not text
        title: "Orbit", // i18n: not text
        light: ["#e9eff0", "#f8fafa", "#2f6d70", "#86a4a6"],
        dark: ["#071016", "#10222a", "#7cc0b8", "#3f6f74"],
    },
    {
        name: "drift", // i18n: not text
        title: "Drift", // i18n: not text
        light: ["#edf0f7", "#b4cff2", "#d9c6ef", "#f5d9bb"],
        dark: ["#0b0f17", "#22487a", "#432f78", "#1d5a66"],
    },
    {
        name: "aurora", // i18n: not text
        title: "Aurora", // i18n: not text
        light: ["#f2f4f9", "#a6d8c4", "#b6c6f0", "#e8cbe4"],
        dark: ["#060a13", "#1e8c6c", "#2a52a3", "#5a2d79"],
    },
    {
        name: "mesh", // i18n: not text
        title: "Mesh", // i18n: not text
        light: ["#d6e4fa", "#f6dbe6", "#dcf0e4", "#f3e9cf"],
        dark: ["#15223e", "#3a1e3c", "#11322d", "#2a2240"],
    },
];
