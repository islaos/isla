// The palette file's colors (colors.json, the palette writer's) with Isla's brand roles as defaults, read by ThemeRegistry.

import Quickshell.Io

// Defaults are the brand's color roles (Laguna on the dark desk), used until
// the palette file loads or for any role it leaves out.
JsonAdapter {
    property string mode: "dark"
    // Laguna, with Abyss as the dark ink that sits on it.
    property string primary: "#49a2fe"
    property string on_primary: "#031020"
    property string secondary: "#92ccff"
    // Coral, the one warm spark.
    property string tertiary: "#fb9769"
    // Desk, Stage and Window.
    property string surface: "#1e1e1e"
    property string surface_container: "#242424"
    property string surface_container_high: "#2c2c2c"
    property string on_surface: "#ffffff"
    // White at 66% and 14% over the surface, opaque: the themes read
    // these as CSS colors, where 8 hex digits mean #rrggbbaa.
    property string on_surface_variant: "#b3b3b3"
    property string outline: "#3c3c3c"
    // Signal, for errors.
    property string error: "#f45058"
}
