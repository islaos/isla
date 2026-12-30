// Isla's built-in themes (Dark, Light, Palette) as theme files would write them, from the live palette.
.pragma library

// Each entry has the shape of a user theme file (docs/themes.md): an id, a
// name, a variant and the tokens it gives; derive.js fills in the rest.
// `palette` is colors.json (ThemeColors): the palette writer rewrites it on
// the light and dark toggle (Super+Shift+T).

// The palette's light color, which plays ink on a dark sheet: `on_surface`
// in a dark palette, `surface` in a light one.
function lightOf(palette) {
    return palette.mode === "light" ? palette.surface : palette.on_surface;
}

// Dark: the island and every view on pure black, the palette's accent;
// the ladder above black is derived (1.28:1 per step).
function dark(palette) {
    return {
        id: "dark",
        name: "Dark", // i18n: not text
        variant: "dark",
        tokens: {
            sheet: "#000000",
            ink: lightOf(palette),
            accent: palette.primary,
            danger: palette.error,
        },
    };
}

// Light: everything light, the resting pill included, with a soft shadow
// (the light-final mock's option B).
function light(palette) {
    return {
        id: "light",
        name: "Light", // i18n: not text
        variant: "light",
        tokens: {
            rest: "#f9fafc",
            sheet: "#eff1f5",
            raised: "#e5e7ed",
            overlay: "#f9fafc",
            hover: "#e2e4ea",
            ink: "#474962",
            accent: palette.primary,
        },
    };
}

// Palette: the palette's own roles. When the asked variant is not the
// palette's mode (Light forced while the palette is dark, say), the brand's
// surfaces stand in and only the accent comes from the palette.
function ownPalette(palette, variant) {
    const own = palette.mode === variant || (variant === "dark" && palette.mode !== "light");
    let tokens;
    if (own)
        tokens = {
            sheet: palette.surface,
            raised: palette.surface_container,
            overlay: palette.surface_container_high,
            ink: palette.on_surface,
            inkDim: palette.on_surface_variant,
            inkFaint: palette.outline,
            accent: palette.primary,
            inkOnAccent: palette.on_primary,
            danger: palette.error,
        };
    else if (variant === "dark")
        tokens = {
            sheet: "#1e1e1e",
            raised: "#242424",
            overlay: "#2c2c2c",
            ink: "#ffffff",
            accent: palette.primary,
        };
    else
        tokens = {
            sheet: "#f3eee6",
            ink: "#031020",
            accent: palette.primary,
        };
    return {
        id: "palette",
        name: "Palette", // i18n: not text
        variant: variant,
        tokens: tokens,
    };
}

// Every built-in entry, the defaults first.
function all(palette) {
    return [dark(palette), light(palette), ownPalette(palette, "dark"), ownPalette(palette, "light")]; // i18n: not text
}
