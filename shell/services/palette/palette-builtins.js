// The palettes Isla ships (Laguna, ADW) in the m-prefixed keys, and GNOME's ANSI set for palettes without terminal colors.
.pragma library

// GNOME's terminal colors (ADW), the ANSI set for palettes without one.
const ansi = {
    dark: {
        normal: ["#241f31", "#c01c28", "#2ec27e", "#f5c211", "#1e78e4", "#9841bb", "#0ab9dc", "#c0bfbc"],
        bright: ["#5e5c64", "#ed333b", "#57e389", "#f8e45c", "#51a1ff", "#c061cb", "#4fd2fd", "#ffffff"],
    },
    light: {
        normal: ["#171421", "#c01c28", "#26a269", "#a2734c", "#12488b", "#a347ba", "#2aa1b3", "#d0cfcc"],
        bright: ["#5e5c64", "#f66151", "#33d17a", "#e5a50a", "#3584e4", "#c061cb", "#33c7de", "#ffffff"],
    },
};

// Built-in palettes in the m-prefixed keys, one entry per mode. Laguna is
// the brand's (the island's own defaults, ThemeColors); ADW is GNOME's
// Adwaita, ported from the community palette the desk ran.
const builtins = [
    {
        id: "laguna",
        name: "Laguna", // i18n: not text
        dark: {
            mPrimary: "#49a2fe",
            mOnPrimary: "#031020",
            mSecondary: "#92ccff",
            mTertiary: "#fb9769",
            mError: "#f45058",
            mSurface: "#1e1e1e",
            mOnSurface: "#ffffff",
            mSurfaceVariant: "#242424",
            mOnSurfaceVariant: "#b3b3b3",
            mOutline: "#3c3c3c",
        },
        light: {
            mPrimary: "#1d6fd1",
            mOnPrimary: "#ffffff",
            mSecondary: "#3a6a99",
            mTertiary: "#b8541f",
            mError: "#c4313a",
            mSurface: "#f3eee6",
            mOnSurface: "#031020",
            mSurfaceVariant: "#ebe5db",
            mOnSurfaceVariant: "#3e4a57",
            mOutline: "#b9b2a8",
        },
    },
    {
        id: "adw",
        name: "ADW", // i18n: not text
        dark: {
            mPrimary: "#3584e4",
            mOnPrimary: "#ffffff",
            mSecondary: "#1b467c",
            mTertiary: "#ffffff",
            mError: "#c01c28",
            mSurface: "#242424",
            mOnSurface: "#ffffff",
            mSurfaceVariant: "#1e1e1e",
            mOnSurfaceVariant: "#ffffff",
            mOutline: "#3d3846",
            terminal: {
                background: "#1e1e1e",
                foreground: "#ffffff",
                cursor: "#3584e4",
                cursorText: "#ffffff",
                selectionBg: "#3584e4",
                selectionFg: "#ffffff",
            },
        },
        light: {
            mPrimary: "#3584e4",
            mOnPrimary: "#ffffff",
            mSecondary: "#2e3436",
            mTertiary: "#2ec27e",
            mError: "#e01b24",
            mSurface: "#fafafa",
            mOnSurface: "#2e3436",
            mSurfaceVariant: "#ffffff",
            mOnSurfaceVariant: "#2e3436",
            mOutline: "#d6d6d6",
            terminal: {
                background: "#ffffff",
                foreground: "#2e3436",
                cursor: "#3584e4",
                cursorText: "#ffffff",
                selectionBg: "#3584e4",
                selectionFg: "#ffffff",
            },
        },
    },
];
